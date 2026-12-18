import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:provider/provider.dart';
import 'package:quizlet/data/local/match_history_store.dart';
import 'package:quizlet/data/local/pending_score_store.dart';
import 'package:quizlet/repositories/player_repository.dart';
import 'package:quizlet/data/local/player_store.dart';
import 'package:quizlet/view_models/profile_view_model.dart';
import 'package:quizlet/data/local/question_pack_store.dart';
import 'package:quizlet/views/screens/question_packs_screen.dart';
import 'package:quizlet/data/local/quiz_database.dart';

class _LocalPlayers extends Mock implements PlayerRepository {}

const _packTitle = 'Integration pack';
const _questionCount = 5;

/// Pumps frames until [finder] shows something, for work that takes real
/// time such as database writes.
Future<void> _pumpUntil(
  WidgetTester tester,
  Finder finder, {
  Duration timeout = const Duration(seconds: 60),
}) async {
  final end = DateTime.now().add(timeout);
  while (finder.evaluate().isEmpty) {
    if (DateTime.now().isAfter(end)) {
      fail('Timed out waiting for $finder');
    }
    await tester.pump(const Duration(milliseconds: 200));
  }
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.tap(finder.first);
  await tester.pump(const Duration(milliseconds: 300));
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);

/// Fills in the "Add question" dialog with answer A as the correct one.
Future<void> _addQuestion(WidgetTester tester, int number) async {
  await _tap(tester, find.text('Add question'));
  await _pumpUntil(tester, _field('Question'));
  await tester.enterText(_field('Question'), 'Pack question $number?');
  await tester.enterText(_field('Answer A'), 'Right $number');
  await tester.enterText(_field('Answer B'), 'Wrong $number.1');
  await tester.enterText(_field('Answer C'), 'Wrong $number.2');
  await tester.enterText(_field('Answer D'), 'Wrong $number.3');
  await _tap(tester, find.byType(DropdownButtonFormField<int>));
  await _tap(tester, find.text('Answer A').last);
  await _tap(tester, find.text('Save question'));
  await _pumpUntil(tester, find.text('Pack question $number?'));
}

Future<void> _deleteTestData(String uid) async {
  final db = await QuizDatabase.open();
  await db.delete('matches', where: 'owner_uid = ?', whereArgs: [uid]);
  // Deleting the player also deletes their packs and pack questions.
  await db.delete('players', where: 'uid = ?', whereArgs: [uid]);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'question pack: create a pack, play it, then the round is saved in '
    'history but not queued for the leaderboard',
    (tester) async {
      final uid = 'integration-pack-${DateTime.now().millisecondsSinceEpoch}';
      // A signed-in player, so a ranked round would be queued for the
      // leaderboard. Sharing stays off so the test never needs Firebase.
      final owner = LocalPlayer(uid: uid, isGuest: false);
      addTearDown(() => _deleteTestData(uid));
      // Packs belong to a saved player.
      await PlayerStore().save(owner);

      final players = _LocalPlayers();
      when(() => players.open(owner)).thenAnswer((_) async => owner);
      when(
        () => players.watchProfile(owner),
      ).thenAnswer((_) => const Stream.empty());
      final profile = ProfileViewModel(repository: players);
      await profile.setPlayer(owner);

      await tester.pumpWidget(
        ChangeNotifierProvider<ProfileViewModel>.value(
          value: profile,
          child: MaterialApp(
            home: QuestionPacksScreen(ownerUid: uid, canShare: false),
          ),
        ),
      );
      await _pumpUntil(tester, find.text('No packs yet.'));

      // Create the pack.
      await _tap(tester, find.text('New pack'));
      await _pumpUntil(tester, _field('Pack title'));
      await tester.enterText(_field('Pack title'), _packTitle);
      for (var i = 1; i <= _questionCount; i++) {
        await _addQuestion(tester, i);
      }
      await _tap(tester, find.text('Save pack'));
      await _pumpUntil(tester, find.text('$_questionCount questions'));

      final packs = await QuestionPackStore().list(uid);
      expect(packs.single.title, _packTitle);
      expect(packs.single.questionCount, _questionCount);

      // Play it, answering A (the correct answer) every time.
      await _tap(tester, find.text('Play'));
      for (var i = 0; i < _questionCount; i++) {
        await _pumpUntil(
          tester,
          find.text('Question ${i + 1} of $_questionCount'),
        );
        await _tap(tester, find.textContaining(RegExp(r'^A\. ')));
        await _tap(
          tester,
          find.text(
            i + 1 == _questionCount ? 'Finish round' : 'Next question',
          ),
        );
      }
      await _pumpUntil(tester, find.text('Saved to match history'));
      expect(
        find.text('$_questionCount of $_questionCount correct'),
        findsOneWidget,
      );

      final history = await MatchHistoryStore.instance.loadHistory(uid);
      expect(history, hasLength(1));
      expect(history.single.category, _packTitle);
      // Custom packs are not ranked, so nothing waits for the leaderboard.
      expect(await PendingScoreStore().load(uid), isEmpty);
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
