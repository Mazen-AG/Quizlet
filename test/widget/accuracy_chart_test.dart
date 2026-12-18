import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/views/widgets/accuracy_chart.dart';
import 'package:quizlet/data/local/accuracy_store.dart';

import '../helpers/question_harness.dart';

const stats = AccuracyStats(
  byCategory: [
    AccuracyPoint(label: 'Science', correct: 8, total: 10),
    AccuracyPoint(label: 'History', correct: 1, total: 4),
  ],
  recentMatches: [
    AccuracyPoint(label: '14/12', correct: 2, total: 5),
    AccuracyPoint(label: '15/12', correct: 3, total: 5),
    AccuracyPoint(label: '16/12', correct: 4, total: 4),
  ],
  outcomes: {'correct': 9, 'incorrect': 3, 'skipped': 1, 'timedOut': 1},
);

Future<void> pumpCard(
  WidgetTester tester,
  Future<AccuracyStats> Function(String) load, {
  Size size = const Size(400, 900),
}) async {
  setScreenSize(tester, size);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: AccuracyCard(ownerUid: 'me', load: load),
        ),
      ),
    ),
  );
  await tester.pump();
}

void main() {
  group('AccuracyStats', () {
    test('adds up the overall accuracy', () {
      expect(stats.totalAnswers, 14);
      expect(stats.correctAnswers, 9);
      expect(stats.overallPercent, 64);
      expect(stats.isEmpty, isFalse);
    });

    test('an empty history has no accuracy', () {
      expect(AccuracyStats.empty.isEmpty, isTrue);
      expect(AccuracyStats.empty.overallPercent, 0);
    });

    test('a point gives its ratio and percent', () {
      const point = AccuracyPoint(label: 'x', correct: 1, total: 3);
      expect(point.ratio, closeTo(0.333, 0.001));
      expect(point.percent, 33);
      expect(const AccuracyPoint(label: 'x', correct: 0, total: 0).ratio, 0);
    });
  });

  group('Accuracy charts on the profile', () {
    testWidgets('loads the player\'s statistics', (tester) async {
      String? asked;
      await pumpCard(tester, (uid) async {
        asked = uid;
        return stats;
      });

      expect(asked, 'me');
    });

    testWidgets('shows overall accuracy and a bar per category', (
      tester,
    ) async {
      await pumpCard(tester, (_) async => stats);

      expect(find.text('Accuracy'), findsOneWidget);
      expect(find.text('64%'), findsOneWidget);
      expect(find.text('9 of 14 answers correct in solo rounds'), findsOneWidget);
      expect(find.text('Science'), findsOneWidget);
      expect(find.text('80%'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNWidgets(2));
      expect(find.text('Latest solo matches'), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets('describes the charts for screen readers', (tester) async {
      await pumpCard(tester, (_) async => stats);

      expect(
        find.bySemanticsLabel(RegExp('Science: 80 percent')),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel(RegExp('16/12: 100 percent')),
        findsOneWidget,
      );
    });

    testWidgets('puts the two charts side by side on a tablet', (tester) async {
      await pumpCard(tester, (_) async => stats, size: const Size(1000, 900));

      final bars = tester.getTopLeft(find.text('By category'));
      final trend = tester.getTopLeft(find.text('Latest solo matches'));
      expect(trend.dy, bars.dy);
      expect(trend.dx, greaterThan(bars.dx));
    });

    testWidgets('invites a new player to play first', (tester) async {
      await pumpCard(tester, (_) async => AccuracyStats.empty);

      expect(
        find.text('Play a solo round to see your accuracy charts.'),
        findsOneWidget,
      );
    });

    testWidgets('offers a retry when loading fails', (tester) async {
      var calls = 0;
      await pumpCard(tester, (_) async {
        calls++;
        if (calls == 1) throw StateError('locked');
        return stats;
      });

      expect(find.text('Could not load your accuracy.'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      await tester.pump();
      await tester.pump();

      expect(find.text('64%'), findsOneWidget);
    });
  });
}
