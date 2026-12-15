import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart';

import '../app_exception.dart';

/// Waits between requests so the app never calls the API faster than it
/// allows. Open Trivia DB accepts one request per IP every 5 seconds.
///
/// One instance is shared by the main client and the token client, because
/// the limit applies to every call the device makes.
class RateLimiter {
  RateLimiter(this.minInterval, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Duration minInterval;
  final DateTime Function() _clock;
  DateTime? _nextSlot;

  /// Completes when the next request may be sent, and books that slot.
  Future<void> waitForSlot() async {
    final now = _clock();
    final slot = _nextSlot == null || _nextSlot!.isBefore(now)
        ? now
        : _nextSlot!;
    _nextSlot = slot.add(minInterval);
    final wait = slot.difference(now);
    if (wait > Duration.zero) await Future<void>.delayed(wait);
  }
}

/// Spaces requests out with [RateLimiter] and retries timeouts, server
/// errors and rate-limit answers with exponential backoff
/// (base, base × 2, base × 4 …).
class RetryInterceptor extends Interceptor {
  RetryInterceptor({
    required Dio dio,
    required RateLimiter rateLimiter,
    required this.maxRetries,
    required this.baseDelay,
    Future<void> Function(Duration delay)? sleep,
  }) : _dio = dio,
       _rateLimiter = rateLimiter,
       _sleep = sleep ?? ((delay) => Future<void>.delayed(delay));

  final Dio _dio;
  final RateLimiter _rateLimiter;
  final int maxRetries;
  final Duration baseDelay;
  final Future<void> Function(Duration delay) _sleep;

  static const attemptKey = 'retry_attempt';

  /// Backoff before retry number [attempt] (counted from 1).
  Duration backoffFor(int attempt) =>
      baseDelay * math.pow(2, attempt - 1).toInt();

  /// Whether this error is worth another try.
  static bool isRetryable(DioException error) {
    final inner = error.error;
    if (inner is AppException) return inner.retryable;
    return switch (error.type) {
      DioExceptionType.connectionTimeout ||
      DioExceptionType.sendTimeout ||
      DioExceptionType.receiveTimeout ||
      DioExceptionType.transformTimeout => true,
      DioExceptionType.badResponse =>
        (error.response?.statusCode ?? 0) >= 500 ||
            error.response?.statusCode == 429,
      _ => false,
    };
  }

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    await _rateLimiter.waitForSlot();
    handler.next(options);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    final attempt = (options.extra[attemptKey] as int?) ?? 0;
    if (!isRetryable(err) || attempt >= maxRetries) {
      return handler.next(err);
    }

    options.extra[attemptKey] = attempt + 1;
    await _sleep(backoffFor(attempt + 1));
    try {
      // The repeated call runs through every interceptor again, including
      // this one, so it keeps counting its own attempts.
      final response = await _dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (error) {
      handler.next(error);
    }
  }
}
