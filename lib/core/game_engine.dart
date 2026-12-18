import 'dart:math';

import '../models/trivia_question.dart';

/// Points for one answer: a base value, a bonus for the seconds left on the
/// timer, and a bonus for answering several questions correctly in a row.
class Scoring {
  const Scoring._();

  static const basePoints = 10;

  /// Extra points for every correct answer after the first in a streak.
  static const streakStep = 5;

  /// The streak bonus stops growing at this value.
  static const maxStreakBonus = 25;

  /// [streak] counts this answer, so the first correct answer has streak 1.
  static int streakBonus(int streak) =>
      streak <= 1 ? 0 : min((streak - 1) * streakStep, maxStreakBonus);

  static int pointsFor({
    required bool correct,
    required int secondsLeft,
    required int streak,
  }) {
    if (!correct) return 0;
    return basePoints + max<int>(secondsLeft, 0) + streakBonus(streak);
  }
}

/// Counts consecutive correct answers for each player of a round.
class StreakTracker {
  StreakTracker(int players)
    : _current = List.filled(players, 0),
      _best = List.filled(players, 0);

  final List<int> _current;
  final List<int> _best;

  int current(int player) => _current[player];
  int best(int player) => _best[player];

  /// Records an answer and returns the player's streak after it.
  /// A wrong, skipped or timed-out answer ends the streak.
  int record(int player, bool correct) {
    _current[player] = correct ? _current[player] + 1 : 0;
    _best[player] = max(_best[player], _current[player]);
    return _current[player];
  }
}

/// The answers that the 50/50 lifeline hides: always two wrong answers, and
/// never the correct one.
List<String> fiftyFiftyHidden(TriviaQuestion question, {Random? random}) {
  final wrong =
      question.answers
          .where((answer) => answer != question.correctAnswer)
          .toList()
        ..shuffle(random);
  return wrong.take(2).toList();
}

enum GamePhase { setup, playing, finished }

/// The state of a round: setup → playing → finished. Other moves are errors.
class GameStateMachine {
  GamePhase _phase = GamePhase.setup;

  GamePhase get phase => _phase;
  bool get isSetup => _phase == GamePhase.setup;
  bool get isPlaying => _phase == GamePhase.playing;
  bool get isFinished => _phase == GamePhase.finished;

  void start() {
    if (_phase != GamePhase.setup) {
      throw StateError('A round can only start from setup, not $_phase.');
    }
    _phase = GamePhase.playing;
  }

  void finish() {
    if (_phase != GamePhase.playing) {
      throw StateError('Only a round in play can finish, not $_phase.');
    }
    _phase = GamePhase.finished;
  }
}

enum ChallengeOutcome {
  waiting('Waiting for both scores'),
  won('You won!'),
  lost('Your friend won.'),
  tie('Tie');

  const ChallengeOutcome(this.label);

  final String label;
}

/// Compares the two scores of a friend challenge. Until both players have
/// finished, the result is [ChallengeOutcome.waiting].
ChallengeOutcome compareChallenge(int? yours, int? theirs) {
  if (yours == null || theirs == null) return ChallengeOutcome.waiting;
  if (yours == theirs) return ChallengeOutcome.tie;
  return yours > theirs ? ChallengeOutcome.won : ChallengeOutcome.lost;
}
