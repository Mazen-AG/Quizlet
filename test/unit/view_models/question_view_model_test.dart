import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quizlet/models/game_settings.dart';
import 'package:quizlet/models/match_result.dart';
import 'package:quizlet/view_models/question_view_model.dart';
import 'package:quizlet/data/local/sample_questions.dart';
import 'package:quizlet/data/api/trivia_api.dart';
import 'package:quizlet/models/trivia_question.dart';
import 'package:quizlet/repositories/trivia_repository.dart';

class MockTriviaRepository extends Mock implements TriviaRepository {}

GameSettings settings({List<String> players = const []}) => GameSettings(
  category: 'Science',
  difficulty: 'Easy',
  questionCount: sampleQuestions.length,
  playerNames: players,
);

void main() {
  late MockTriviaRepository trivia;
  final models = <QuestionViewModel>[];

  setUpAll(() {
    registerFallbackValue(settings());
    registerFallbackValue(sampleQuestions.first);
  });

  setUp(() => trivia = MockTriviaRepository());

  // Cancels the countdown of every round a test started.
  tearDown(() {
    for (final model in models) {
      model.dispose();
    }
    models.clear();
  });

  /// A round with the sample questions, given as a custom pack.
  Future<QuestionViewModel> packRound({List<String> players = const []}) async {
    final model = QuestionViewModel(
      settings: settings(players: players),
      loadQuestions: (_) async => sampleQuestions,
      trivia: trivia,
    );
    models.add(model);
    await model.load();
    return model;
  }

  QuestionViewModel apiRound() {
    final model = QuestionViewModel(settings: settings(), trivia: trivia);
    models.add(model);
    return model;
  }

  group('loading', () {
    test('starts at the first question with the full time', () async {
      final model = await packRound();

      expect(model.questions, sampleQuestions);
      expect(model.index, 0);
      expect(model.secondsLeft, QuestionViewModel.questionSeconds);
      expect(model.answered, isFalse);
      expect(model.isPack, isTrue);
      expect(model.sourceLabel, 'Custom question pack');
    });

    test('loads an online round from the repository', () async {
      when(() => trivia.loadRound(any())).thenAnswer(
        (_) async => (questions: sampleQuestions, offline: false),
      );
      final model = apiRound();

      await model.load();

      expect(model.questions, hasLength(sampleQuestions.length));
      expect(model.sourceLabel, 'Questions from Open Trivia Database');
      verifyNever(() => trivia.markShown(any()));
    });

    test('marks offline questions as shown so they do not repeat', () async {
      when(() => trivia.loadRound(any())).thenAnswer(
        (_) async => (questions: sampleQuestions, offline: true),
      );
      when(() => trivia.markShown(any())).thenAnswer((_) async {});
      final model = apiRound();

      await model.load();

      expect(model.offline, isTrue);
      verify(() => trivia.markShown(sampleQuestions.first)).called(1);
    });

    test('shows the API error message', () async {
      when(
        () => trivia.loadRound(any()),
      ).thenThrow(const TriviaException('Too few questions'));
      final model = apiRound();

      await model.load();

      expect(model.error, 'Too few questions');
      expect(model.questions, isEmpty);
    });

    test('explains a challenge that cannot load', () async {
      final model = QuestionViewModel(
        settings: settings(),
        challengeId: 'c1',
        loadQuestions: (_) async => throw Exception('offline'),
        trivia: trivia,
      );
      models.add(model);

      await model.load();

      expect(model.error, contains('challenge'));
    });

    test('plays the sample round after an error', () async {
      when(
        () => trivia.loadRound(any()),
      ).thenThrow(const TriviaException('Offline'));
      final model = apiRound();
      await model.load();

      model.playSamples();

      expect(model.error, isNull);
      expect(model.usingSamples, isTrue);
      expect(model.questions, sampleQuestions);
      expect(model.sourceLabel, 'Sample round');
    });
  });

  group('answering', () {
    test('a correct answer scores base points plus the time left', () async {
      final model = await packRound();

      model.answer('Jupiter');

      expect(model.feedback, AnswerOutcome.correct.label);
      expect(model.score, 10 + QuestionViewModel.questionSeconds);
    });

    test('a wrong answer scores nothing', () async {
      final model = await packRound();

      model.answer('Mars');

      expect(model.feedback, AnswerOutcome.incorrect.label);
      expect(model.selectedAnswer, 'Mars');
      expect(model.score, 0);
    });

    test('a question can only be answered once', () async {
      final model = await packRound();

      model.answer('Mars');
      model.answer('Jupiter');

      expect(model.selectedAnswer, 'Mars');
      expect(model.score, 0);
    });

    test('correct answers in a row build a streak', () async {
      final model = await packRound();

      model.answer('Jupiter');
      model.next();
      model.answer('Cairo');

      expect(model.streak, 2);
      // 30 for the first answer, then 30 plus a 5-point streak bonus.
      expect(model.score, 65);
    });

    test('tells the screen when a question starts and ends', () async {
      var started = 0;
      var ended = 0;
      final model = QuestionViewModel(
        settings: settings(),
        loadQuestions: (_) async => sampleQuestions,
        trivia: trivia,
      )
        ..onQuestionStarted = () { started++; }
        ..onQuestionEnded = () { ended++; };
      models.add(model);

      await model.load();
      model.answer('Jupiter');
      model.next();

      expect(started, 2);
      expect(ended, 1);
    });
  });

  group('lifelines', () {
    test('50/50 hides two wrong answers and can be used once', () async {
      final model = await packRound();

      model.useFiftyFifty();

      expect(model.hiddenAnswers, hasLength(2));
      expect(model.hiddenAnswers, isNot(contains('Jupiter')));
      expect(model.canUseFiftyFifty, isFalse);

      model.answer('Jupiter');
      model.next();
      expect(model.hiddenAnswers, isEmpty);
      expect(model.canUseFiftyFifty, isFalse);
    });

    test('skip ends the question without points, once per round', () async {
      final model = await packRound();

      model.skip();

      expect(model.feedback, AnswerOutcome.skipped.label);
      expect(model.score, 0);
      model.next();
      expect(model.canSkip, isFalse);
    });
  });

  group('pass-and-play', () {
    test('players take turns and keep their own scores', () async {
      final model = await packRound(players: ['Ana', 'Bob']);

      expect(model.players[model.player], 'Ana');
      model.answer('Jupiter');
      model.next();

      expect(model.players[model.player], 'Bob');
      expect(model.score, 0);
    });

    test('each player has their own lifelines', () async {
      final model = await packRound(players: ['Ana', 'Bob']);

      model.useFiftyFifty();
      model.answer('Jupiter');
      model.next();

      expect(model.canUseFiftyFifty, isTrue);
    });
  });

  group('finishing', () {
    test('next returns nothing until the last question', () async {
      final model = await packRound();

      expect(model.next(), isNull, reason: 'not answered yet');
      model.answer('Jupiter');
      expect(model.next(), isNull);
      expect(model.index, 1);
    });

    test('returns the result with every answer after the last one', () async {
      final model = await packRound(players: ['Ana', 'Bob']);
      MatchResult? result;

      for (var i = 0; i < sampleQuestions.length; i++) {
        model.answer(sampleQuestions[i].correctAnswer);
        result = model.next();
      }

      expect(result, isNotNull);
      expect(result!.category, 'Science');
      expect(result.isSample, isFalse);
      expect(result.answers, hasLength(sampleQuestions.length));
      expect(result.players.map((player) => player.name), ['Ana', 'Bob']);
      expect(model.next(), isNull, reason: 'the round is already finished');
    });

    test('a sample round is saved as mixed trivia', () async {
      when(
        () => trivia.loadRound(any()),
      ).thenThrow(const TriviaException('Offline'));
      final model = apiRound();
      await model.load();
      model.playSamples();
      MatchResult? result;

      for (var i = 0; i < sampleQuestions.length; i++) {
        model.answer(null);
        result = model.next();
      }

      expect(result?.isSample, isTrue);
      expect(result?.category, 'Mixed trivia');
    });
  });

  group('countdown', () {
    // Widget tests fail if a timer is still running when the body ends,
    // so these rounds are closed in the test itself.
    void close(QuestionViewModel model) {
      models.remove(model);
      model.dispose();
    }

    testWidgets('counts down every second', (tester) async {
      final model = await packRound();

      await tester.pump(const Duration(seconds: 5));

      expect(model.secondsLeft, QuestionViewModel.questionSeconds - 5);
      close(model);
    });

    testWidgets('ends the question when the time runs out', (tester) async {
      final model = await packRound();

      await tester.pump(
        const Duration(seconds: QuestionViewModel.questionSeconds),
      );

      expect(model.feedback, AnswerOutcome.timedOut.label);
      expect(model.secondsLeft, 0);
      expect(model.score, 0);
      close(model);
    });

    testWidgets('stops counting once answered', (tester) async {
      final model = await packRound();

      await tester.pump(const Duration(seconds: 3));
      model.answer('Jupiter');
      await tester.pump(const Duration(seconds: 5));

      expect(model.secondsLeft, QuestionViewModel.questionSeconds - 3);
      close(model);
    });
  });

  test('answering before the questions load does nothing', () {
    final model = QuestionViewModel(
      settings: settings(),
      loadQuestions: (_) async => const <TriviaQuestion>[],
      trivia: trivia,
    );
    models.add(model);

    model.answer('Jupiter');

    expect(model.answered, isFalse);
  });
}
