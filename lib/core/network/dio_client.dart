import 'package:dio/dio.dart';

import '../config/env.dart';
import 'interceptors/error_mapping_interceptor.dart';
import 'interceptors/logging_interceptor.dart';
import 'interceptors/retry_interceptor.dart';
import 'interceptors/token_interceptor.dart';

/// Builds the one configured [Dio] client the whole app uses.
///
/// Interceptor order matters. Requests pass through them top to bottom and
/// responses and errors do the same:
///
/// 1. [LoggingInterceptor] (dev builds only) sees everything first.
/// 2. [TokenInterceptor] adds the session token and recovers from code 3/4.
/// 3. [ErrorMappingInterceptor] turns codes and Dio errors into AppException.
/// 4. [RetryInterceptor] spaces requests out and retries with backoff.
class DioClient {
  DioClient._(this.dio, this.tokenInterceptor);

  final Dio dio;
  final TokenInterceptor tokenInterceptor;

  factory DioClient.create(
    Env env, {
    HttpClientAdapter? adapter,
    TokenSource? tokenSource,
    Future<void> Function(Duration delay)? sleep,
    void Function(String line)? log,
  }) {
    BaseOptions options() => BaseOptions(
      baseUrl: env.triviaBaseUrl,
      connectTimeout: env.connectTimeout,
      receiveTimeout: env.receiveTimeout,
      headers: env.defaultHeaders,
      responseType: ResponseType.json,
    );

    final rateLimiter = RateLimiter(env.minRequestInterval);

    // A small client just for token requests. It shares the rate limiter so
    // token calls also respect the API's limit.
    final tokenDio = Dio(options());
    if (adapter != null) tokenDio.httpClientAdapter = adapter;
    tokenDio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) async {
          await rateLimiter.waitForSlot();
          handler.next(request);
        },
      ),
    );

    final dio = Dio(options());
    if (adapter != null) dio.httpClientAdapter = adapter;

    final tokenInterceptor = TokenInterceptor(
      tokenSource: tokenSource ?? OpenTdbTokenSource(tokenDio),
      dio: dio,
    );

    dio.interceptors.addAll([
      if (env.enableHttpLogging) LoggingInterceptor(log: log),
      tokenInterceptor,
      ErrorMappingInterceptor(),
      RetryInterceptor(
        dio: dio,
        rateLimiter: rateLimiter,
        maxRetries: env.maxRetries,
        baseDelay: env.retryBaseDelay,
        sleep: sleep,
      ),
    ]);

    return DioClient._(dio, tokenInterceptor);
  }
}
