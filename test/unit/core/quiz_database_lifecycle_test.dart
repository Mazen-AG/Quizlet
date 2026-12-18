import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/data/local/quiz_database.dart';

/// Moves the test app to the background one state at a time, the way the
/// phone does: resumed → inactive → hidden → paused.
void goToBackground(WidgetTester tester) {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

/// Brings the test app back: paused → hidden → inactive → resumed.
void comeBack(WidgetTester tester) {
  for (final state in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
}

void main() {
  testWidgets('schedules closing when the app goes to the background', (
    tester,
  ) async {
    // Safe to call more than once; it only listens once.
    QuizDatabase.closeWhenInactive();
    QuizDatabase.closeWhenInactive();
    expect(QuizDatabase.closeScheduled, isFalse);

    goToBackground(tester);
    expect(QuizDatabase.closeScheduled, isTrue);

    comeBack(tester);
  });

  testWidgets('coming back before the delay keeps the database open', (
    tester,
  ) async {
    QuizDatabase.closeWhenInactive();
    goToBackground(tester);
    await tester.pump(const Duration(seconds: 2));

    comeBack(tester);

    expect(QuizDatabase.closeScheduled, isFalse);
  });

  testWidgets('closes after the delay in the background', (tester) async {
    QuizDatabase.closeWhenInactive();
    goToBackground(tester);

    await tester.pump(QuizDatabase.closeDelay + const Duration(seconds: 1));

    expect(QuizDatabase.closeScheduled, isFalse);
    // Closing when nothing is open is safe.
    await QuizDatabase.close();
    comeBack(tester);
  });
}
