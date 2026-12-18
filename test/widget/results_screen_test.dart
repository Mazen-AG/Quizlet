import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/models/match_result.dart';
import 'package:quizlet/views/screens/results_screen.dart';

import '../helpers/question_harness.dart';

MatchResult soloResult() => MatchResult(
  playedAt: DateTime(2026, 12, 16, 15),
  category: 'Science',
  difficulty: 'Easy',
  isSample: false,
  players: const [MatchPlayer(name: 'You', score: 42)],
  answers: const [
    MatchAnswer(
      playerIndex: 0,
      question: 'Largest planet?',
      selectedAnswer: 'Jupiter',
      correctAnswer: 'Jupiter',
      outcome: AnswerOutcome.correct,
      seconds: 3,
    ),
    MatchAnswer(
      playerIndex: 0,
      question: 'Capital of Egypt?',
      selectedAnswer: null,
      correctAnswer: 'Cairo',
      outcome: AnswerOutcome.timedOut,
      seconds: 20,
    ),
  ],
);

Future<void> pumpResults(WidgetTester tester, MatchResult result, Size size) {
  setScreenSize(tester, size);
  // Without an owner the screen does not save, so no database is needed.
  return tester.pumpWidget(MaterialApp(home: ResultsScreen(result: result)));
}

void main() {
  testWidgets('shows the final score, accuracy and time taken', (tester) async {
    await pumpResults(tester, soloResult(), const Size(400, 1600));

    expect(find.text('Results & Review'), findsOneWidget);
    expect(find.text('Solo round'), findsOneWidget);
    expect(find.text('Final score'), findsOneWidget);
    expect(find.text('42 pts'), findsOneWidget);
    expect(find.text('1 of 2 correct'), findsOneWidget);
    expect(find.text('23s total'), findsOneWidget);
  });

  testWidgets('reviews each answer with the correct one', (tester) async {
    await pumpResults(tester, soloResult(), const Size(400, 1600));

    expect(find.text('Answer review'), findsOneWidget);
    expect(find.text('1. Largest planet?'), findsOneWidget);
    expect(find.text('Answer given: Jupiter'), findsOneWidget);
    expect(find.text('2. Capital of Egypt?'), findsOneWidget);
    expect(find.text('Answer given: No answer'), findsOneWidget);
    expect(find.text('Correct answer: Cairo'), findsOneWidget);
    expect(find.text('3s taken'), findsOneWidget);
    expect(find.text('Time’s up'), findsOneWidget);
  });

  testWidgets('lists every player for pass-and-play', (tester) async {
    final result = MatchResult(
      playedAt: DateTime(2026, 12, 16),
      category: 'History',
      difficulty: 'Hard',
      isSample: false,
      players: const [
        MatchPlayer(name: 'Ana', score: 60),
        MatchPlayer(name: 'Bob', score: 25),
      ],
      answers: const [],
    );

    await pumpResults(tester, result, const Size(400, 1600));

    expect(find.text('Pass-and-play'), findsOneWidget);
    expect(find.text('Player scores'), findsOneWidget);
    expect(find.text('60 pts'), findsOneWidget);
    expect(find.text('25 pts'), findsOneWidget);
  });

  testWidgets('puts the score beside the review on a tablet', (tester) async {
    await pumpResults(tester, soloResult(), const Size(1100, 900));

    final score = tester.getTopLeft(find.text('Final score'));
    final review = tester.getTopLeft(find.text('Answer review'));
    expect(review.dx, greaterThan(score.dx));
  });
}
