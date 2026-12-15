import 'package:dio/dio.dart';

import '../app_exception.dart';

/// Converts Dio errors and Open Trivia DB's own `response_code` values into
/// the app's [AppException] types with messages a player can understand.
///
/// Open Trivia DB always answers HTTP 200 and puts the real status in the
/// body:
///
/// | code | meaning           | mapped to                     |
/// |------|-------------------|-------------------------------|
/// | 0    | success           | (passed through)              |
/// | 1    | no results        | [NoResultsException]          |
/// | 2    | invalid parameter | [InvalidParameterException]   |
/// | 3    | token not found   | [TokenException]              |
/// | 4    | token empty       | [TokenException]              |
/// | 5    | rate limit        | [RateLimitException]          |
class ErrorMappingInterceptor extends Interceptor {
  /// Maps an Open Trivia DB response code, or returns null for success.
  static AppException? fromResponseCode(Object? code) {
    return switch (code) {
      null || 0 => null,
      1 => const NoResultsException(),
      2 => const InvalidParameterException(),
      3 || 4 => const TokenException(),
      5 => const RateLimitException(),
      _ => const UnknownAppException(),
    };
  }

  /// Maps a transport-level [DioException] to an [AppException].
  static AppException fromDioException(DioException error) {
    final inner = error.error;
    if (inner is AppException) return inner;

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const TimeoutAppException();
      case DioExceptionType.connectionError:
        return const OfflineException();
      case DioExceptionType.badResponse:
        final status = error.response?.statusCode ?? 0;
        if (status == 429) return const RateLimitException();
        if (status >= 500) return const ServerException();
        return UnknownAppException('The server answered with error $status.');
      case DioExceptionType.cancel:
        return const UnknownAppException('The request was cancelled.');
      case DioExceptionType.badCertificate:
        return const UnknownAppException(
          'The server certificate is not valid.',
        );
      case DioExceptionType.unknown:
        // SocketException and similar end up here on some platforms.
        return const OfflineException();
    }
  }

  @override
  void onResponse(Response response, ResponseInterceptorHandler handler) {
    final data = response.data;
    if (data is Map) {
      final mapped = fromResponseCode(data['response_code']);
      if (mapped != null) {
        return handler.reject(
          DioException(
            requestOptions: response.requestOptions,
            response: response,
            type: DioExceptionType.badResponse,
            error: mapped,
            message: mapped.message,
          ),
          // Let the retry interceptor see a rate-limit answer.
          true,
        );
      }
    }
    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final mapped = fromDioException(err);
    handler.next(err.copyWith(error: mapped, message: mapped.message));
  }
}
