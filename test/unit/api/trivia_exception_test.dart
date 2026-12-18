import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/data/api/trivia_api.dart';

void main() {
  group('TriviaException.forResponseCode (API codes to messages)', () {
    test('code 0 and a missing code are not errors', () {
      expect(TriviaException.forResponseCode(0), isNull);
      expect(TriviaException.forResponseCode(null), isNull);
    });

    test('code 1: not enough questions', () {
      expect(
        TriviaException.forResponseCode(1)!.message,
        contains('too few questions'),
      );
    });

    test('code 2: invalid parameter', () {
      expect(TriviaException.forResponseCode(2)!.message, contains('rejected'));
    });

    test('codes 3 and 4: token problems', () {
      expect(TriviaException.forResponseCode(3)!.message, contains('session'));
      expect(TriviaException.forResponseCode(4)!.message, contains('session'));
    });

    test('code 5: rate limit', () {
      expect(
        TriviaException.forResponseCode(5)!.message,
        contains('Too many requests'),
      );
    });

    test('unknown codes get a general message', () {
      expect(TriviaException.forResponseCode(99), isNotNull);
    });

    test('API errors do not fall back to the offline cache', () {
      for (final code in [1, 2, 3, 4, 5]) {
        expect(TriviaException.forResponseCode(code)!.canUseCache, isFalse);
      }
    });
  });

  group('TriviaException.fromDio (Dio errors to messages)', () {
    final request = RequestOptions(path: '/api.php');

    DioException error(DioExceptionType type, {int? status, Object? data}) =>
        DioException(
          requestOptions: request,
          type: type,
          response: status == null
              ? null
              : Response<Object?>(
                  requestOptions: request,
                  statusCode: status,
                  data: data,
                ),
        );

    test('timeouts say so and allow cached questions', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
      ]) {
        final problem = TriviaException.fromDio(error(type));
        expect(problem.message, contains('too long'));
        expect(problem.canUseCache, isTrue);
      }
    });

    test('no connection allows cached questions', () {
      final problem = TriviaException.fromDio(
        error(DioExceptionType.connectionError),
      );
      expect(problem.message, contains('connection'));
      expect(problem.canUseCache, isTrue);
    });

    test('HTTP 429 becomes the rate-limit message', () {
      final problem = TriviaException.fromDio(
        error(DioExceptionType.badResponse, status: 429),
      );
      expect(problem.message, contains('Too many requests'));
    });

    test('a server error allows cached questions', () {
      final problem = TriviaException.fromDio(
        error(DioExceptionType.badResponse, status: 500),
      );
      expect(problem.canUseCache, isTrue);
    });

    test('an API code inside an error response is used', () {
      final problem = TriviaException.fromDio(
        error(
          DioExceptionType.badResponse,
          status: 400,
          data: {'response_code': 2},
        ),
      );
      expect(problem.message, contains('rejected'));
    });

    test('keeps a TriviaException that an interceptor already made', () {
      const original = TriviaException('Custom');
      final problem = TriviaException.fromDio(
        DioException(requestOptions: request, error: original),
      );
      expect(problem, same(original));
    });
  });
}
