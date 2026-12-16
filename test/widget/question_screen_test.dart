import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/question_harness.dart';

const _options = ['A. Mars', 'B. Jupiter', 'C. Venus', 'D. Earth'];

int _visibleOptions() =>
    _options.where((label) => find.text(label).evaluate().isNotEmpty).length;

Future<void> _tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.tap(find.text(text));
  await tester.pump();
}

void main() {
  group('Question screen', () {
    testWidgets('shows the question, four options, timer, score and lifelines', (
      tester,
    ) async {
      await pumpQuestionScreen(tester);

      expect(find.text('Question 1 of 5'), findsOneWidget);
      expect(
        find.text('Which planet is the largest in our solar system?'),
        findsOneWidget,
      );
      for (final option in _options) {
        expect(find.text(option), findsOneWidget);
      }
      expect(find.text('20s left'), findsOneWidget);
      expect(find.text('Score 0'), findsOneWidget);
      expect(find.text('50/50'), findsOneWidget);
      expect(find.text('Skip'), findsOneWidget);
      await closeScreen(tester);
    });

    testWidgets('a correct answer scores base points plus time left', (
      tester,
    ) async {
      await pumpQuestionScreen(tester);

      await _tap(tester, 'B. Jupiter');

      expect(find.text('Correct! · Correct answer: Jupiter'), findsOneWidget);
      expect(find.text('Score 30'), findsOneWidget);
      expect(find.text('Next question'), findsOneWidget);
      await closeScreen(tester);
    });

    testWidgets('a wrong answer scores nothing and shows the right one', (
      tester,
    ) async {
      await pumpQuestionScreen(tester);

      await _tap(tester, 'A. Mars');

      expect(find.text('Incorrect · Correct answer: Jupiter'), findsOneWidget);
      expect(find.text('Score 0'), findsOneWidget);
      await closeScreen(tester);
    });

    testWidgets('the countdown runs and ends the question at zero', (
      tester,
    ) async {
      await pumpQuestionScreen(tester);

      await tester.pump(const Duration(seconds: 5));
      expect(find.text('15s left'), findsOneWidget);

      await tester.pump(const Duration(seconds: 15));
      expect(find.text('Time’s up · Correct answer: Jupiter'), findsOneWidget);
      await closeScreen(tester);
    });

    testWidgets('answers in a row build a streak bonus', (tester) async {
      await pumpQuestionScreen(tester);

      await _tap(tester, 'B. Jupiter'); // 10 + 20
      await _tap(tester, 'Next question');
      await _tap(tester, 'D. Cairo'); // 10 + 20 + 5 streak bonus

      expect(find.text('Streak 2'), findsOneWidget);
      expect(find.text('Score 65'), findsOneWidget);
      await closeScreen(tester);
    });

    testWidgets('50/50 removes two wrong answers and can be used once', (
      tester,
    ) async {
      await pumpQuestionScreen(tester);

      await _tap(tester, '50/50');

      expect(_visibleOptions(), 2);
      expect(find.text('B. Jupiter'), findsOneWidget);
      final button = tester.widget<OutlinedButton>(
        find.widgetWithText(OutlinedButton, '50/50'),
      );
      expect(button.onPressed, isNull);
      await closeScreen(tester);
    });

    testWidgets('skip moves on without points', (tester) async {
      await pumpQuestionScreen(tester);

      await _tap(tester, 'Skip');

      expect(find.text('Skipped · Correct answer: Jupiter'), findsOneWidget);
      expect(find.text('Score 0'), findsOneWidget);
      await closeScreen(tester);
    });

    testWidgets('pass-and-play gives each player a turn', (tester) async {
      await pumpQuestionScreen(tester, players: ['Ana', 'Bob']);

      expect(find.text('Ana’s turn'), findsOneWidget);
      await _tap(tester, 'B. Jupiter');
      await _tap(tester, 'Next question');

      expect(find.text('Bob’s turn'), findsOneWidget);
      expect(find.text('Question 2 of 5'), findsOneWidget);
      // Bob starts with his own score.
      expect(find.text('Score 0'), findsOneWidget);
      await closeScreen(tester);
    });
  });

  group('Responsive answer layout', () {
    double top(WidgetTester tester, String text) =>
        tester.getTopLeft(find.text(text)).dy;

    testWidgets('phone portrait: answers in one column', (tester) async {
      await pumpQuestionScreen(tester, size: const Size(400, 900));

      expect(top(tester, 'B. Jupiter'), greaterThan(top(tester, 'A. Mars')));
      expect(top(tester, 'C. Venus'), greaterThan(top(tester, 'B. Jupiter')));
      await closeScreen(tester);
    });

    testWidgets('tablet: answers in a 2×2 grid', (tester) async {
      await pumpQuestionScreen(tester, size: const Size(1024, 900));

      expect(top(tester, 'A. Mars'), top(tester, 'B. Jupiter'));
      expect(top(tester, 'C. Venus'), top(tester, 'D. Earth'));
      expect(top(tester, 'C. Venus'), greaterThan(top(tester, 'A. Mars')));
      await closeScreen(tester);
    });

    testWidgets('phone landscape: answers in a 2×2 grid', (tester) async {
      await pumpQuestionScreen(tester, size: const Size(560, 400));

      expect(top(tester, 'A. Mars'), top(tester, 'B. Jupiter'));
      await closeScreen(tester);
    });

    testWidgets('rotating keeps the question, lifelines and timer', (
      tester,
    ) async {
      await pumpQuestionScreen(tester, size: const Size(400, 900));
      await tester.pump(const Duration(seconds: 5));
      await _tap(tester, '50/50');

      // Rotate to landscape.
      tester.view.physicalSize = const Size(900, 400);
      await tester.pump();

      expect(find.text('Question 1 of 5'), findsOneWidget);
      expect(find.text('15s left'), findsOneWidget);
      expect(_visibleOptions(), 2);

      await tester.pump(const Duration(seconds: 1));
      expect(find.text('14s left'), findsOneWidget);
      await closeScreen(tester);
    });
  });
}
