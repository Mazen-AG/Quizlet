import 'package:dio/dio.dart';

import '../app_exception.dart';

/// Gets a token from Open Trivia DB's token endpoint.
///
/// Kept as a separate type so tests can swap in a fake without a server.
abstract class TokenSource {
  /// Asks for a brand new session token.
  Future<String> requestToken();

  /// Resets an existing token once it has served every question.
  Future<String> resetToken(String token);
}

/// [TokenSource] that calls `/api_token.php` on Open Trivia DB.
///
/// It uses its own [Dio] (without the token interceptor) so asking for a
/// token cannot loop back into this interceptor.
class OpenTdbTokenSource implements TokenSource {
  OpenTdbTokenSource(this._dio);

  final Dio _dio;

  @override
  Future<String> requestToken() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api_token.php',
      queryParameters: {'command': 'request'},
    );
    return _readToken(response.data);
  }

  @override
  Future<String> resetToken(String token) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/api_token.php',
      queryParameters: {'command': 'reset', 'token': token},
    );
    return _readToken(response.data);
  }

  String _readToken(Map<String, dynamic>? data) {
    final token = data?['token'];
    if (data?['response_code'] != 0 || token is! String || token.isEmpty) {
      throw const TokenException();
    }
    return token;
  }
}

/// The "header" interceptor for Quiz Arena.
///
/// * Before each question request (`/api.php`) it makes sure a session token
///   exists and adds it as the `token` parameter, so questions do not repeat
///   within a session.
/// * When the API answers with response code 3 (token not found) it requests
///   a new token, and with code 4 (token empty, every question used) it
///   resets the token. Either way it repeats the original request once.
class TokenInterceptor extends Interceptor {
  TokenInterceptor({required TokenSource tokenSource, required Dio dio})
    : _tokenSource = tokenSource,
      _dio = dio;

  final TokenSource _tokenSource;

  /// The main client, used to repeat a request with the new token.
  final Dio _dio;

  String? _token;

  /// Shared while a token request is in flight, so parallel requests do not
  /// each ask for their own token.
  Future<String>? _pendingToken;

  static const _questionPath = '/api.php';
  static const _retriedKey = 'token_retried';

  /// The current token, exposed for tests and debugging.
  String? get token => _token;

  bool _needsToken(RequestOptions options) =>
      options.path.endsWith(_questionPath);

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (!_needsToken(options)) return handler.next(options);
    try {
      _token ??= await _ensureToken();
      options.queryParameters['token'] = _token;
      handler.next(options);
    } on DioException catch (error) {
      handler.reject(error, true);
    } catch (error) {
      // Without a token the API still works, questions may just repeat.
      handler.next(options);
    }
  }

  @override
  Future<void> onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) async {
    final options = response.requestOptions;
    final code = response.data is Map ? response.data['response_code'] : null;
    final alreadyRetried = options.extra[_retriedKey] == true;

    if (!_needsToken(options) || (code != 3 && code != 4) || alreadyRetried) {
      return handler.next(response);
    }

    try {
      final oldToken = _token;
      if (code == 4 && oldToken != null) {
        _token = await _tokenSource.resetToken(oldToken);
      } else {
        _token = await _tokenSource.requestToken();
      }
      options.extra[_retriedKey] = true;
      options.queryParameters['token'] = _token;
      final retried = await _dio.fetch<dynamic>(options);
      handler.resolve(retried);
    } on DioException catch (error) {
      handler.reject(error, true);
    } catch (_) {
      handler.reject(
        DioException(
          requestOptions: options,
          response: response,
          error: const TokenException(),
        ),
        true,
      );
    }
  }

  Future<String> _ensureToken() {
    return _pendingToken ??= _tokenSource.requestToken().whenComplete(
      () => _pendingToken = null,
    );
  }

  /// Forgets the token, for example when the player signs out.
  void clear() => _token = null;
}
