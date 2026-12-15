import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

const _environment = String.fromEnvironment(
  'TRIVIA_ENV',
  defaultValue: kDebugMode ? 'dev' : 'prod',
);
const _isDev = _environment == 'dev';
const _baseUrl = _isDev
    ? String.fromEnvironment(
        'TRIVIA_DEV_BASE_URL',
        defaultValue: 'https://opentdb.com',
      )
    : String.fromEnvironment(
        'TRIVIA_PROD_BASE_URL',
        defaultValue: 'https://opentdb.com',
      );
const _timeoutSeconds = _isDev
    ? int.fromEnvironment('TRIVIA_DEV_TIMEOUT_SECONDS', defaultValue: 8)
    : int.fromEnvironment('TRIVIA_PROD_TIMEOUT_SECONDS', defaultValue: 8);
const _accept = _isDev
    ? String.fromEnvironment(
        'TRIVIA_DEV_ACCEPT',
        defaultValue: 'application/json',
      )
    : String.fromEnvironment(
        'TRIVIA_PROD_ACCEPT',
        defaultValue: 'application/json',
      );
const _questionsPath = '/api.php';
const _requestInterval = Duration(seconds: 5, milliseconds: 100);

Dio createTriviaClient() {
  const timeout = Duration(seconds: _timeoutSeconds);
  final dio = Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: timeout,
      receiveTimeout: timeout,
      headers: {Headers.acceptHeader: _accept},
    ),
  );
  dio.interceptors.addAll([
    _SessionTokenInterceptor(dio),
    _RetryInterceptor(dio),
    _ErrorInterceptor(),
    if (kDebugMode && _isDev) _LogInterceptor(),
  ]);
  return dio;
}

Object? _responseCode(Object? data) {
  return data is Map ? data['response_code'] : null;
}

class TriviaException implements Exception {
  const TriviaException(this.message, {this.canUseCache = false});

  final String message;
  final bool canUseCache;

  static TriviaException? forResponseCode(Object? code) {
    return switch (code) {
      null || 0 => null,
      1 => const TriviaException(
        'There are too few questions for those settings. '
        'Choose fewer questions or a different filter.',
      ),
      2 => const TriviaException('The trivia service rejected these settings.'),
      3 || 4 => const TriviaException(
        'Could not refresh the trivia session. Try again.',
      ),
      5 => const TriviaException(
        'Too many requests. Wait a few seconds and try again.',
      ),
      _ => const TriviaException(
        'The trivia service could not load this data.',
      ),
    };
  }

  static TriviaException fromDio(DioException error) {
    if (error.error case final TriviaException problem) return problem;
    if (error.response?.statusCode == 429) return forResponseCode(5)!;

    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => const TriviaException(
        'The trivia service took too long to respond. Try again.',
        canUseCache: true,
      ),
      DioExceptionType.connectionError => const TriviaException(
        'Could not reach the trivia service. Check your connection.',
        canUseCache: true,
      ),
      _ =>
        forResponseCode(_responseCode(error.response?.data)) ??
            TriviaException(
              'The trivia service is unavailable. Try again.',
              canUseCache: (error.response?.statusCode ?? 0) >= 500,
            ),
    };
  }
}

class _SessionTokenInterceptor extends Interceptor {
  _SessionTokenInterceptor(this._dio);

  final Dio _dio;
  static const _refreshedKey = 'refreshedTriviaToken';
  String? _token;
  Future<String>? _tokenRequest;

  Future<String> _getToken() async {
    final token = _token;
    if (token != null) return token;

    // Two rounds starting together can share the same token request.
    final pending = _tokenRequest;
    if (pending != null) return pending;
    final request = _requestToken();
    _tokenRequest = request;
    try {
      final token = await request;
      _token = token;
      return token;
    } finally {
      _tokenRequest = null;
    }
  }

  Future<String> _requestToken() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api_token.php',
      queryParameters: {'command': 'request'},
    );
    final token = response.data?['token'];
    if (token is String && token.isNotEmpty) return token;

    const problem = TriviaException('Could not start a trivia session.');
    throw DioException(
      requestOptions: response.requestOptions,
      response: response,
      error: problem,
      message: problem.message,
    );
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (options.path != _questionsPath) {
      handler.next(options);
      return;
    }
    try {
      options.queryParameters['token'] = await _getToken();
      handler.next(options);
    } on DioException catch (error) {
      handler.reject(error);
    }
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    final request = response.requestOptions;
    final code = _responseCode(response.data);
    if (request.path != _questionsPath || (code != 3 && code != 4)) {
      handler.next(response);
      return;
    }

    if (_token == request.queryParameters['token']) _token = null;
    if (request.extra[_refreshedKey] == true) {
      handler.next(response);
      return;
    }

    try {
      final replay = await _dio.fetch<dynamic>(
        request.copyWith(extra: {...request.extra, _refreshedKey: true}),
      );
      handler.resolve(replay);
    } on DioException catch (error) {
      handler.reject(error);
    }
  }
}

class _RetryInterceptor extends Interceptor {
  _RetryInterceptor(this._dio);

  static const _retryCountKey = 'triviaRetryCount';
  static const _maxRetries = 2;
  final Dio _dio;
  final _sinceLastRequest = Stopwatch();
  Future<void> _requestQueue = Future<void>.value();

  int _retryCount(RequestOptions request) {
    return request.extra[_retryCountKey] as int? ?? 0;
  }

  bool _canRetry(RequestOptions request) {
    return _retryCount(request) < _maxRetries &&
        request.cancelToken?.isCancelled != true;
  }

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Space out categories, tokens, questions, and retries on this client.
    _requestQueue = _requestQueue.then((_) async {
      final remaining = _requestInterval - _sinceLastRequest.elapsed;
      if (_sinceLastRequest.isRunning && remaining > Duration.zero) {
        await Future<void>.delayed(remaining);
      }
      final cancelled = options.cancelToken?.cancelError;
      if (cancelled != null) {
        handler.reject(cancelled);
        return;
      }
      _sinceLastRequest
        ..reset()
        ..start();
      handler.next(options);
    });
  }

  Future<Response<dynamic>> _retry(RequestOptions request) async {
    final count = _retryCount(request);
    await Future<void>.delayed(_requestInterval * (count + 1));
    return _dio.fetch<dynamic>(
      request.copyWith(extra: {...request.extra, _retryCountKey: count + 1}),
    );
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) async {
    if (_responseCode(response.data) != 5 ||
        !_canRetry(response.requestOptions)) {
      handler.next(response);
      return;
    }

    try {
      handler.resolve(await _retry(response.requestOptions));
    } on DioException catch (error) {
      handler.reject(error);
    }
  }

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) async {
    final status = error.response?.statusCode ?? 0;
    final retryable = switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout => true,
      DioExceptionType.badResponse => status == 429 || status >= 500,
      _ => false,
    };
    if (!retryable || !_canRetry(error.requestOptions)) {
      handler.next(error);
      return;
    }

    try {
      handler.resolve(await _retry(error.requestOptions));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }
}

class _ErrorInterceptor extends Interceptor {
  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    final error = TriviaException.forResponseCode(_responseCode(response.data));
    if (error == null) {
      handler.next(response);
      return;
    }

    handler.reject(
      DioException(
        requestOptions: response.requestOptions,
        response: response,
        error: error,
        message: error.message,
      ),
    );
  }

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) {
    final problem = TriviaException.fromDio(error);
    handler.next(error.copyWith(error: problem, message: problem.message));
  }
}

class _LogInterceptor extends Interceptor {
  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    // Log the endpoint without its query parameters or session token.
    debugPrint('Trivia ${options.method} ${options.path}');
    handler.next(options);
  }

  @override
  void onResponse(
    Response<dynamic> response,
    ResponseInterceptorHandler handler,
  ) {
    debugPrint('Trivia ${response.statusCode} ${response.requestOptions.path}');
    handler.next(response);
  }

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) {
    debugPrint('Trivia ${error.type.name} ${error.requestOptions.path}');
    handler.next(error);
  }
}
