import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quizlet/models/game_settings.dart';
import 'package:quizlet/data/api/trivia_api.dart';
import 'package:quizlet/data/local/trivia_cache.dart';
import 'package:quizlet/models/trivia_question.dart';
import 'package:quizlet/repositories/trivia_repository.dart';

class MockTriviaApi extends Mock implements TriviaApi {}

class MockTriviaCache extends Mock implements TriviaCache {}

const settings = GameSettings(
  category: 'Science',
  difficulty: 'Easy',
  questionCount: 5,
  playerNames: [],
);

List<TriviaQuestion> questions(int count) => [
  for (var i = 0; i < count; i++)
    TriviaQuestion(
      text: 'Q$i',
      answers: ['A$i', 'B$i', 'C$i', 'D$i'],
      correctAnswer: 'A$i',
      category: 'Science',
      difficulty: 'easy',
    ),
];

void main() {
  late MockTriviaApi api;
  late MockTriviaCache cache;
  late TriviaRepository repository;

  setUpAll(() {
    registerFallbackValue(settings);
    registerFallbackValue(<TriviaQuestion>[]);
    registerFallbackValue(questions(1).single);
    registerFallbackValue(<int, String>{});
  });

  setUp(() {
    api = MockTriviaApi();
    cache = MockTriviaCache();
    repository = TriviaRepository(api: api, cache: cache);
  });

  group('loadRound', () {
    test('returns online questions and caches them for offline play', () async {
      final online = questions(5);
      when(() => api.fetchQuestions(settings)).thenAnswer((_) async => online);
      when(() => cache.saveQuestions(any())).thenAnswer((_) async {});

      final round = await repository.loadRound(settings);

      expect(round.offline, isFalse);
      expect(round.questions, same(online));
      verify(() => cache.saveQuestions(online)).called(1);
      verifyNever(() => cache.loadQuestions(any()));
    });

    test('still returns online questions if caching fails', () async {
      when(
        () => api.fetchQuestions(settings),
      ).thenAnswer((_) async => questions(5));
      when(() => cache.saveQuestions(any())).thenThrow(StateError('disk full'));

      final round = await repository.loadRound(settings);

      expect(round.questions, hasLength(5));
    });

    test('plays cached questions when the API cannot be reached', () async {
      when(() => api.fetchQuestions(settings)).thenThrow(
        const TriviaException('No connection', canUseCache: true),
      );
      when(
        () => cache.loadQuestions(settings),
      ).thenAnswer((_) async => questions(5));

      final round = await repository.loadRound(settings);

      expect(round.offline, isTrue);
      expect(round.questions, hasLength(5));
    });

    test('explains when there are not enough cached questions', () async {
      when(() => api.fetchQuestions(settings)).thenThrow(
        const TriviaException('No connection', canUseCache: true),
      );
      when(
        () => cache.loadQuestions(settings),
      ).thenAnswer((_) async => questions(3));

      await expectLater(
        repository.loadRound(settings),
        throwsA(
          isA<TriviaException>().having(
            (e) => e.message,
            'message',
            contains('Not enough saved questions'),
          ),
        ),
      );
    });

    test('shows API errors that the cache cannot fix', () async {
      const problem = TriviaException('Too few questions');
      when(() => api.fetchQuestions(settings)).thenThrow(problem);

      await expectLater(repository.loadRound(settings), throwsA(same(problem)));
      verifyNever(() => cache.loadQuestions(any()));
    });
  });

  group('loadCategories', () {
    const categories = {9: 'General Knowledge', 17: 'Science & Nature'};

    test('returns API categories and saves them', () async {
      when(() => api.fetchCategories()).thenAnswer((_) async => categories);
      when(() => cache.saveCategories(any())).thenAnswer((_) async {});

      final result = await repository.loadCategories();

      expect(result.categories, categories);
      expect(result.offline, isFalse);
      verify(() => cache.saveCategories(categories)).called(1);
    });

    test('uses saved categories when offline', () async {
      when(
        () => api.fetchCategories(),
      ).thenThrow(const TriviaException('Offline', canUseCache: true));
      when(() => cache.loadCategories()).thenAnswer((_) async => categories);

      final result = await repository.loadCategories();

      expect(result.categories, categories);
      expect(result.offline, isTrue);
    });

    test('fails when offline with nothing saved', () async {
      when(
        () => api.fetchCategories(),
      ).thenThrow(const TriviaException('Offline', canUseCache: true));
      when(() => cache.loadCategories()).thenAnswer((_) async => {});

      await expectLater(
        repository.loadCategories(),
        throwsA(isA<TriviaException>()),
      );
    });
  });

  test('markShown records the question in the cache', () async {
    final question = questions(1).single;
    when(() => cache.markShown(question)).thenAnswer((_) async {});

    await repository.markShown(question);

    verify(() => cache.markShown(question)).called(1);
  });
}
