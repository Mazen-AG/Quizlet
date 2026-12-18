import 'dart:math';

class MatchResult {
  MatchResult({
    String? id,
    required this.playedAt,
    required this.category,
    required this.difficulty,
    required this.isSample,
    required List<MatchPlayer> players,
    required List<MatchAnswer> answers,
  }) : id =
           id ??
           '${playedAt.microsecondsSinceEpoch}-${Random.secure().nextInt(0x7fffffff)}',
       players = List.unmodifiable(players),
       answers = List.unmodifiable(answers);

  final String id;
  final DateTime playedAt;
  final String category;
  final String difficulty;
  final bool isSample;
  final List<MatchPlayer> players;
  final List<MatchAnswer> answers;
}

class MatchPlayer {
  const MatchPlayer({required this.name, required this.score});

  final String name;
  final int score;
}

enum AnswerOutcome {
  correct('Correct!'),
  incorrect('Incorrect'),
  skipped('Skipped'),
  timedOut('Time’s up');

  const AnswerOutcome(this.label);

  final String label;
}

class MatchAnswer {
  const MatchAnswer({
    required this.playerIndex,
    required this.question,
    required this.selectedAnswer,
    required this.correctAnswer,
    required this.outcome,
    required this.seconds,
  });

  final int playerIndex;
  final String question;
  final String? selectedAnswer;
  final String correctAnswer;
  final AnswerOutcome outcome;
  final int seconds;
}

class MatchSummary {
  const MatchSummary({
    required this.id,
    required this.playedAt,
    required this.category,
    required this.playerCount,
    required this.score,
    required this.isSample,
  });

  final String id;
  final DateTime playedAt;
  final String category;
  final int playerCount;
  final int score;
  final bool isSample;
}
