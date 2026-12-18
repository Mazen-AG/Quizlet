import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/data/api/trivia_api.dart';
import 'package:quizlet/data/api/trivia_client.dart';

import '../../helpers/fake_http_adapter.dart';

// The retry interceptor spaces requests about five seconds apart to respect
// the Open Trivia Database rate limit, so these tests take some seconds.
const _slow = Timeout(Duration(minutes: 2));

/// The real configured client from the app, with the network replaced.
Dio clientWith(FakeHttpAdapter adapter) =>
    createTriviaClient()..httpClientAdapter = adapter;

FakeReply tokenReply(String token) => (
  status: 200,
  body: {'response_code': 0, 'response_message': 'ok', 'token': token},
);

void main() {
  test('creates one client with four interceptors and JSON headers', () {
    final dio = createTriviaClient();
    expect(dio.options.baseUrl, isNotEmpty);
    expect(dio.options.headers[Headers.acceptHeader], 'application/json');
    expect(dio.options.connectTimeout, isNotNull);
    // Token, retry, error mapping and (in debug/dev builds) logging.
    expect(dio.interceptors.length, greaterThanOrEqualTo(4));
  });

  group('Token interceptor', () {
    test(
      'requests a session token and adds it to question requests',
      () async {
        final adapter = FakeHttpAdapter((request) {
          if (request.path == '/api_token.php') return tokenReply('T1');
          return (status: 200, body: questionsBody(1));
        });

        await clientWith(adapter).get<Object?>('/api.php');

        final token = adapter.requestsTo('/api_token.php').single;
        expect(token.queryParameters['command'], 'request');
        expect(
          adapter.requestsTo('/api.php').single.queryParameters['token'],
          'T1',
        );
      },
      timeout: _slow,
    );

    test(
      'reuses the token for the next question request',
      () async {
        final adapter = FakeHttpAdapter((request) {
          if (request.path == '/api_token.php') return tokenReply('T1');
          return (status: 200, body: questionsBody(1));
        });
        final dio = clientWith(adapter);

        await dio.get<Object?>('/api.php');
        await dio.get<Object?>('/api.php');

        expect(adapter.requestsTo('/api_token.php'), hasLength(1));
        expect(
          adapter.requestsTo('/api.php').map((r) => r.queryParameters['token']),
          ['T1', 'T1'],
        );
      },
      timeout: _slow,
    );

    test(
      'does not add a token to category requests',
      () async {
        final adapter = FakeHttpAdapter(
          (_) => (status: 200, body: {'trivia_categories': <Object>[]}),
        );

        await clientWith(adapter).get<Object?>('/api_category.php');

        expect(adapter.requestsTo('/api_token.php'), isEmpty);
        expect(
          adapter.requests.single.queryParameters.containsKey('token'),
          isFalse,
        );
      },
      timeout: _slow,
    );

    for (final code in [3, 4]) {
      test(
        'recovers from an expired token (response code $code)',
        () async {
          var tokens = 0;
          final adapter = FakeHttpAdapter((request) {
            if (request.path == '/api_token.php') {
              tokens++;
              return tokenReply('T$tokens');
            }
            // The first token has expired; the new one works.
            return request.queryParameters['token'] == 'T1'
                ? (status: 200, body: questionsBody(0, responseCode: code))
                : (status: 200, body: questionsBody(3));
          });

          final response = await clientWith(
            adapter,
          ).get<Map<String, dynamic>>('/api.php');

          expect(response.data!['response_code'], 0);
          expect(response.data!['results'], hasLength(3));
          expect(adapter.requestsTo('/api_token.php'), hasLength(2));
          expect(
            adapter
                .requestsTo('/api.php')
                .map((r) => r.queryParameters['token']),
            ['T1', 'T2'],
          );
        },
        timeout: _slow,
      );
    }

    test(
      'gives up after one refresh if the new token also fails',
      () async {
        var tokens = 0;
        final adapter = FakeHttpAdapter((request) {
          if (request.path == '/api_token.php') {
            tokens++;
            return tokenReply('T$tokens');
          }
          return (status: 200, body: questionsBody(0, responseCode: 3));
        });

        await expectLater(
          clientWith(adapter).get<Object?>('/api.php'),
          throwsA(
            isA<DioException>().having(
              (e) => e.error,
              'error',
              isA<TriviaException>(),
            ),
          ),
        );
        expect(adapter.requestsTo('/api.php'), hasLength(2));
      },
      timeout: _slow,
    );
  });

  group('Error-mapping interceptor', () {
    test(
      'turns API response code 1 into a clear TriviaException',
      () async {
        final adapter = FakeHttpAdapter((request) {
          if (request.path == '/api_token.php') return tokenReply('T1');
          return (status: 200, body: questionsBody(0, responseCode: 1));
        });

        await expectLater(
          clientWith(adapter).get<Object?>('/api.php'),
          throwsA(
            isA<DioException>().having(
              (e) => (e.error! as TriviaException).message,
              'message',
              contains('too few questions'),
            ),
          ),
        );
      },
      timeout: _slow,
    );

    test(
      'turns a 404 into an app exception',
      () async {
        final adapter = FakeHttpAdapter((_) => (status: 404, body: {}));

        await expectLater(
          clientWith(adapter).get<Object?>('/api_category.php'),
          throwsA(
            isA<DioException>().having(
              (e) => e.error,
              'error',
              isA<TriviaException>(),
            ),
          ),
        );
      },
      timeout: _slow,
    );
  });

  group('Retry interceptor', () {
    test(
      'retries a server error and returns the later success',
      () async {
        var calls = 0;
        final adapter = FakeHttpAdapter((_) {
          calls++;
          return calls == 1
              ? (status: 500, body: {})
              : (
                  status: 200,
                  body: {
                    'trivia_categories': [
                      {'id': 9, 'name': 'General Knowledge'},
                    ],
                  },
                );
        });

        final response = await clientWith(
          adapter,
        ).get<Map<String, dynamic>>('/api_category.php');

        expect(response.statusCode, 200);
        expect(adapter.requests, hasLength(2));
      },
      timeout: _slow,
    );

    test(
      'retries API rate-limit code 5 and spaces the requests out',
      () async {
        var calls = 0;
        final adapter = FakeHttpAdapter((_) {
          calls++;
          return calls == 1
              ? (status: 200, body: {'response_code': 5})
              : (status: 200, body: {'response_code': 0, 'trivia_categories': []});
        });
        final watch = Stopwatch()..start();

        await clientWith(adapter).get<Object?>('/api_category.php');

        expect(adapter.requests, hasLength(2));
        // The API allows one request every five seconds.
        expect(watch.elapsed, greaterThanOrEqualTo(const Duration(seconds: 5)));
      },
      timeout: _slow,
    );

    test(
      'does not retry a client error such as 404',
      () async {
        final adapter = FakeHttpAdapter((_) => (status: 404, body: {}));

        await expectLater(
          clientWith(adapter).get<Object?>('/api_category.php'),
          throwsA(isA<DioException>()),
        );
        expect(adapter.requests, hasLength(1));
      },
      timeout: _slow,
    );

    test(
      'stops after two retries',
      () async {
        final adapter = FakeHttpAdapter((_) => (status: 503, body: {}));

        await expectLater(
          clientWith(adapter).get<Object?>('/api_category.php'),
          throwsA(isA<DioException>()),
        );
        expect(adapter.requests, hasLength(3));
      },
      timeout: _slow,
    );
  });
}
