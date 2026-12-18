import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quizlet/views/screens/game_setup_screen.dart';
import 'package:quizlet/data/api/trivia_api.dart';
import 'package:quizlet/repositories/trivia_repository.dart';

import '../helpers/question_harness.dart';

class MockTriviaRepository extends Mock implements TriviaRepository {}

void main() {
  late MockTriviaRepository trivia;
  GameSettings? started;

  setUp(() {
    started = null;
    trivia = MockTriviaRepository();
    when(() => trivia.loadCategories()).thenAnswer(
      (_) async => (
        categories: {9: 'General Knowledge', 17: 'Science & Nature'},
        offline: false,
      ),
    );
  });

  Future<void> pumpSetup(
    WidgetTester tester, {
    bool passAndPlay = false,
    Size size = const Size(400, 1400),
  }) async {
    setScreenSize(tester, size);
    await tester.pumpWidget(
      MaterialApp(
        home: GameSetupScreen(
          trivia: trivia,
          initialPassAndPlay: passAndPlay,
          onStart: (settings) => started = settings,
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> start(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Start quiz'));
    await tester.tap(find.text('Start quiz'));
    await tester.pump();
  }

  Finder playerField(int number) =>
      find.widgetWithText(TextFormField, 'Player $number');

  testWidgets('loads categories from the API repository', (tester) async {
    await pumpSetup(tester);

    verify(() => trivia.loadCategories()).called(1);
    expect(find.text('Loading categories…'), findsNothing);
    expect(find.text('Retry categories'), findsNothing);
  });

  testWidgets('offers a retry when categories cannot load', (tester) async {
    when(
      () => trivia.loadCategories(),
    ).thenAnswer((_) async => throw const TriviaException('Offline'));

    await pumpSetup(tester);

    expect(find.text('Retry categories'), findsOneWidget);
  });

  testWidgets('starts a solo round with the default 10 questions', (
    tester,
  ) async {
    await pumpSetup(tester);

    await start(tester);

    expect(started, isNotNull);
    expect(started!.playerNames, isEmpty);
    expect(started!.questionCount, 10);
  });

  testWidgets('offers 5 to 50 questions', (tester) async {
    await pumpSetup(tester);

    await tester.tap(find.text('10').first);
    await tester.pumpAndSettle();

    expect(find.text('5').last, findsOneWidget);
    expect(find.text('50').last, findsOneWidget);
    expect(find.text('55'), findsNothing);
    expect(find.text('0'), findsNothing);
  });

  group('Pass-and-play names', () {
    testWidgets('shows two name fields by default', (tester) async {
      await pumpSetup(tester, passAndPlay: true);

      expect(playerField(1), findsOneWidget);
      expect(playerField(2), findsOneWidget);
      expect(playerField(3), findsNothing);
    });

    testWidgets('requires every name', (tester) async {
      await pumpSetup(tester, passAndPlay: true);
      await tester.enterText(playerField(1), 'Ana');

      await start(tester);

      expect(find.text('Enter a player name'), findsOneWidget);
      expect(started, isNull);
    });

    testWidgets('rejects the same name twice, ignoring case and spaces', (
      tester,
    ) async {
      await pumpSetup(tester, passAndPlay: true);
      await tester.enterText(playerField(1), 'Ana');
      await tester.enterText(playerField(2), ' ana ');

      await start(tester);

      expect(find.text('Use a different name'), findsNWidgets(2));
      expect(started, isNull);
    });

    testWidgets('starts with unique, trimmed names', (tester) async {
      await pumpSetup(tester, passAndPlay: true);
      await tester.enterText(playerField(1), ' Ana ');
      await tester.enterText(playerField(2), 'Bob');

      await start(tester);

      expect(started?.playerNames, ['Ana', 'Bob']);
    });

    testWidgets('keeps typed names when the screen rotates', (tester) async {
      await pumpSetup(tester, passAndPlay: true);
      await tester.enterText(playerField(1), 'Ana');

      tester.view.physicalSize = const Size(1400, 700);
      await tester.pump();

      expect(find.text('Ana'), findsOneWidget);
    });
  });
}
