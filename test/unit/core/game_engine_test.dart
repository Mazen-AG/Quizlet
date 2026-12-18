import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/core/game_engine.dart';
import 'package:quizlet/models/trivia_question.dart';

void main() {
  group('Scoring with time bonus and streaks', () {
    test('a wrong answer scores nothing, even with time left', () {
      expect(
        Scoring.pointsFor(correct: false, secondsLeft: 20, streak: 0),
        0,
      );
    });

    test('a correct answer scores base points plus seconds left', () {
      expect(
        Scoring.pointsFor(correct: true, secondsLeft: 12, streak: 1),
        Scoring.basePoints + 12,
      );
    });

    test('a faster answer scores more than a slower one', () {
      final fast = Scoring.pointsFor(correct: true, secondsLeft: 18, streak: 1);
      final slow = Scoring.pointsFor(correct: true, secondsLeft: 3, streak: 1);
      expect(fast, greaterThan(slow));
    });

    test('negative seconds never reduce the score', () {
      expect(
        Scoring.pointsFor(correct: true, secondsLeft: -5, streak: 1),
        Scoring.basePoints,
      );
    });

    test('the first correct answer has no streak bonus', () {
      expect(Scoring.streakBonus(0), 0);
      expect(Scoring.streakBonus(1), 0);
    });

    test('each extra answer in a row adds the streak step', () {
      expect(Scoring.streakBonus(2), Scoring.streakStep);
      expect(Scoring.streakBonus(3), 2 * Scoring.streakStep);
    });

    test('the streak bonus is capped', () {
      expect(Scoring.streakBonus(100), Scoring.maxStreakBonus);
      expect(
        Scoring.pointsFor(correct: true, secondsLeft: 0, streak: 50),
        Scoring.basePoints + Scoring.maxStreakBonus,
      );
    });
  });

  group('StreakTracker', () {
    test('counts correct answers in a row and resets on a miss', () {
      final streaks = StreakTracker(1);
      expect(streaks.record(0, true), 1);
      expect(streaks.record(0, true), 2);
      expect(streaks.record(0, true), 3);
      expect(streaks.record(0, false), 0);
      expect(streaks.current(0), 0);
      expect(streaks.best(0), 3);
    });

    test('keeps a separate streak for each pass-and-play player', () {
      final streaks = StreakTracker(2);
      streaks.record(0, true);
      streaks.record(1, false);
      streaks.record(0, true);
      streaks.record(1, true);

      expect(streaks.current(0), 2);
      expect(streaks.current(1), 1);
    });
  });

  group('50/50 lifeline', () {
    const question = TriviaQuestion(
      text: 'Largest planet?',
      answers: ['Mars', 'Jupiter', 'Venus', 'Earth'],
      correctAnswer: 'Jupiter',
    );

    test('always removes exactly two wrong answers', () {
      for (var seed = 0; seed < 200; seed++) {
        final hidden = fiftyFiftyHidden(question, random: Random(seed));
        expect(hidden, hasLength(2));
        expect(hidden.toSet(), hasLength(2));
        expect(hidden, isNot(contains('Jupiter')));
        expect(question.answers, containsAll(hidden));
      }
    });

    test('leaves the correct answer and one wrong answer', () {
      final hidden = fiftyFiftyHidden(question, random: Random(1));
      final left = question.answers.where((a) => !hidden.contains(a));
      expect(left, hasLength(2));
      expect(left, contains('Jupiter'));
    });

    test('does not change the question', () {
      fiftyFiftyHidden(question, random: Random(3));
      expect(question.answers, ['Mars', 'Jupiter', 'Venus', 'Earth']);
    });
  });

  group('Game states (setup -> playing -> finished)', () {
    test('a new round starts in setup', () {
      final game = GameStateMachine();
      expect(game.phase, GamePhase.setup);
      expect(game.isSetup, isTrue);
    });

    test('moves from setup to playing to finished', () {
      final game = GameStateMachine()..start();
      expect(game.phase, GamePhase.playing);
      game.finish();
      expect(game.phase, GamePhase.finished);
      expect(game.isFinished, isTrue);
    });

    test('cannot finish a round that has not started', () {
      expect(() => GameStateMachine().finish(), throwsStateError);
    });

    test('cannot start a round twice', () {
      final game = GameStateMachine()..start();
      expect(game.start, throwsStateError);
    });

    test('cannot restart or finish again after finishing', () {
      final game = GameStateMachine()
        ..start()
        ..finish();
      expect(game.start, throwsStateError);
      expect(game.finish, throwsStateError);
    });
  });

  group('Challenge result comparison', () {
    test('waits until both players have a score', () {
      expect(compareChallenge(null, null), ChallengeOutcome.waiting);
      expect(compareChallenge(40, null), ChallengeOutcome.waiting);
      expect(compareChallenge(null, 40), ChallengeOutcome.waiting);
    });

    test('a higher score wins', () {
      expect(compareChallenge(90, 60), ChallengeOutcome.won);
      expect(compareChallenge(60, 90), ChallengeOutcome.lost);
    });

    test('equal scores are a tie, including zero', () {
      expect(compareChallenge(75, 75), ChallengeOutcome.tie);
      expect(compareChallenge(0, 0), ChallengeOutcome.tie);
    });

    test('labels match the challenge screen text', () {
      expect(ChallengeOutcome.won.label, 'You won!');
      expect(ChallengeOutcome.lost.label, 'Your friend won.');
      expect(ChallengeOutcome.tie.label, 'Tie');
    });
  });
}
