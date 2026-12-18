import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:quizlet/models/game_settings.dart';
import 'package:quizlet/repositories/player_repository.dart';
import 'package:quizlet/data/local/player_store.dart';
import 'package:quizlet/view_models/profile_view_model.dart';
import 'package:quizlet/views/screens/question_screen.dart';
import 'package:quizlet/data/local/sample_questions.dart';

class MockPlayerRepository extends Mock implements PlayerRepository {}

const testGuest = LocalPlayer(uid: 'guest1', isGuest: true);

/// Sets the test screen size in logical pixels.
void setScreenSize(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

/// Shows a QuestionScreen with the five sample questions, signed in as a
/// guest, so no network, Firebase or database is used.
Future<void> pumpQuestionScreen(
  WidgetTester tester, {
  List<String> players = const [],
  Size size = const Size(400, 900),
}) async {
  registerFallbackValue(testGuest);
  setScreenSize(tester, size);
  final repository = MockPlayerRepository();
  when(() => repository.open(any())).thenAnswer(
    (call) async => call.positionalArguments.single as LocalPlayer,
  );
  final profile = ProfileViewModel(repository: repository);
  await profile.setPlayer(testGuest);

  await tester.pumpWidget(
    ChangeNotifierProvider<ProfileViewModel>.value(
      value: profile,
      child: MaterialApp(
        home: QuestionScreen(
          settings: GameSettings(
            category: 'Any category',
            difficulty: 'Any difficulty',
            questionCount: sampleQuestions.length,
            playerNames: players,
          ),
          loadQuestions: (_) async => sampleQuestions,
        ),
      ),
    ),
  );
  // Let the questions load.
  await tester.pump();
}

/// Removes the screen so its countdown timer is cancelled.
Future<void> closeScreen(WidgetTester tester) =>
    tester.pumpWidget(const SizedBox());
