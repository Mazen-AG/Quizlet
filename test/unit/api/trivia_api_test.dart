import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/models/game_settings.dart';
import 'package:quizlet/data/api/trivia_api.dart';

import '../../helpers/fake_http_adapter.dart';

/// A plain Dio without interceptors, so these tests check only how TriviaApi
/// builds requests and parses responses.
TriviaApi apiWith(FakeHttpAdapter adapter) {
  final dio = Dio(BaseOptions(baseUrl: 'https://opentdb.test'))
    ..httpClientAdapter = adapter;
  return TriviaApi(dio: dio);
}

const settings = GameSettings(
  category: 'Science',
  difficulty: 'Hard',
  questionCount: 5,
  playerNames: [],
);

void main() {
  group('TriviaApi.fetchCategories', () {
    test('parses categories and skips invalid entries', () async {
      final adapter = FakeHttpAdapter(
        (_) => (
          status: 200,
          body: {
            'trivia_categories': [
              {'id': 9, 'name': 'General Knowledge'},
              {'id': 17, 'name': 'Science & Nature'},
              {'id': 0, 'name': 'Bad id'},
              {'id': 20, 'name': ''},
              {'name': 'No id'},
            ],
          },
        ),
      );

      final categories = await apiWith(adapter).fetchCategories();

      expect(categories, {9: 'General Knowledge', 17: 'Science & Nature'});
      expect(adapter.requests.single.path, '/api_category.php');
    });

    test('loads the list once and reuses it', () async {
      final adapter = FakeHttpAdapter(
        (_) => (
          status: 200,
          body: {
            'trivia_categories': [
              {'id': 9, 'name': 'General Knowledge'},
            ],
          },
        ),
      );
      final api = apiWith(adapter);

      await api.fetchCategories();
      await api.fetchCategories();

      expect(adapter.requests, hasLength(1));
    });

    test('tries again after a failed load', () async {
      var calls = 0;
      final adapter = FakeHttpAdapter((_) {
        calls++;
        return calls == 1
            ? (status: 200, body: {'trivia_categories': <Object>[]})
            : (
                status: 200,
                body: {
                  'trivia_categories': [
                    {'id': 9, 'name': 'General Knowledge'},
                  ],
                },
              );
      });
      final api = apiWith(adapter);

      await expectLater(
        api.fetchCategories(),
        throwsA(isA<TriviaException>()),
      );
      expect(await api.fetchCategories(), {9: 'General Knowledge'});
    });
  });

  group('TriviaApi.fetchQuestions', () {
    test('requests encoded multiple-choice questions with the filters', () async {
      final adapter = FakeHttpAdapter(
        (_) => (status: 200, body: questionsBody(5)),
      );

      final questions = await apiWith(adapter).fetchQuestions(settings);

      final query = adapter.requests.single.queryParameters;
      expect(adapter.requests.single.path, '/api.php');
      expect(query['amount'], 5);
      expect(query['category'], 17);
      expect(query['difficulty'], 'hard');
      expect(query['type'], 'multiple');
      expect(query['encode'], 'url3986');
      expect(questions, hasLength(5));
      expect(questions.first.text, 'Question number 0?');
      expect(questions.first.correctAnswer, 'Right 0');
    });

    test('leaves out difficulty and category when any is chosen', () async {
      final adapter = FakeHttpAdapter(
        (_) => (status: 200, body: questionsBody(10)),
      );

      await apiWith(adapter).fetchQuestions(
        const GameSettings(
          category: 'Any category',
          difficulty: 'Any difficulty',
          questionCount: 10,
          playerNames: [],
        ),
      );

      final query = adapter.requests.single.queryParameters;
      expect(query.containsKey('difficulty'), isFalse);
      expect(query.containsKey('category'), isFalse);
    });

    test('uses the category id chosen from the API list', () async {
      final adapter = FakeHttpAdapter(
        (_) => (status: 200, body: questionsBody(5)),
      );

      await apiWith(adapter).fetchQuestions(
        const GameSettings(
          category: 'Entertainment: Books',
          categoryId: 10,
          difficulty: 'Easy',
          questionCount: 5,
          playerNames: [],
        ),
      );

      expect(adapter.requests.single.queryParameters['category'], 10);
    });

    test('throws a clear message for API response code 1', () async {
      final adapter = FakeHttpAdapter(
        (_) => (status: 200, body: questionsBody(0, responseCode: 1)),
      );

      await expectLater(
        apiWith(adapter).fetchQuestions(settings),
        throwsA(
          isA<TriviaException>().having(
            (e) => e.message,
            'message',
            contains('too few questions'),
          ),
        ),
      );
    });

    test('throws when the API returns no questions', () async {
      final adapter = FakeHttpAdapter(
        (_) => (status: 200, body: questionsBody(0)),
      );

      await expectLater(
        apiWith(adapter).fetchQuestions(settings),
        throwsA(isA<TriviaException>()),
      );
    });

    test('maps a server error to a TriviaException that allows the cache', () async {
      final adapter = FakeHttpAdapter((_) => (status: 503, body: {}));

      await expectLater(
        apiWith(adapter).fetchQuestions(settings),
        throwsA(
          isA<TriviaException>().having((e) => e.canUseCache, 'canUseCache', true),
        ),
      );
    });
  });
}
