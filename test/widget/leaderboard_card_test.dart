import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quizlet/views/widgets/leaderboard_card.dart';
import 'package:quizlet/repositories/leaderboard_repository.dart';
import 'package:quizlet/view_models/leaderboard_view_model.dart';
import 'package:quizlet/view_models/score_sync_controller.dart';

import '../helpers/question_harness.dart';

class MockScoreSync extends Mock implements ScoreSyncController {}

class MockLeaderboardRepository extends Mock implements LeaderboardRepository {}

const global = [
  RankedPlayer('a', 'Alice', 300, 1),
  RankedPlayer('me', 'Saved name', 200, 2),
];
const weekly = [RankedPlayer('b', 'Bob', 90, 1)];

void main() {
  late MockScoreSync sync;
  late MockLeaderboardRepository repository;

  setUpAll(() => registerFallbackValue(() {}));

  setUp(() {
    sync = MockScoreSync();
    repository = MockLeaderboardRepository();
    when(() => sync.ownerUid).thenReturn('me');
    when(() => sync.pendingCount).thenReturn(0);
    when(() => sync.addListener(any())).thenReturn(null);
    when(() => sync.removeListener(any())).thenReturn(null);
    when(
      () => repository.load('me', weekly: false),
    ).thenAnswer((_) async => global);
    when(
      () => repository.load('me', weekly: true),
    ).thenAnswer((_) async => weekly);
  });

  Future<LeaderboardViewModel> pumpCard(
    WidgetTester tester, {
    String? nickname,
  }) async {
    setScreenSize(tester, const Size(500, 1000));
    final board = LeaderboardViewModel(sync, repository: repository);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: LeaderboardCard(board: board, nickname: nickname),
          ),
        ),
      ),
    );
    await tester.pump();
    return board;
  }

  // The weekly board starts a reset timer, and widget tests fail if a timer
  // is still running at the end, so each test closes its board.
  Future<void> close(WidgetTester tester, LeaderboardViewModel board) async {
    await tester.pumpWidget(const SizedBox());
    board.dispose();
  }

  testWidgets('shows the global ranking with your row marked', (tester) async {
    final board = await pumpCard(tester, nickname: 'Champion');

    expect(find.text('Leaderboard'), findsOneWidget);
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('300 pts'), findsOneWidget);
    // Your own row uses the current nickname.
    expect(find.text('Champion (You)'), findsOneWidget);
    await close(tester, board);
  });

  testWidgets('switches to the weekly ranking', (tester) async {
    final board = await pumpCard(tester);

    await tester.tap(find.text('Weekly'));
    await tester.pump();
    await tester.pump();

    expect(find.text('Bob'), findsOneWidget);
    expect(find.text('Alice'), findsNothing);
    expect(
      find.textContaining('since Monday at midnight, Cairo time'),
      findsOneWidget,
    );
    await close(tester, board);
  });

  testWidgets('explains a failed load', (tester) async {
    when(
      () => repository.load('me', weekly: false),
    ).thenAnswer((_) async => throw Exception('offline'));

    final board = await pumpCard(tester);

    expect(find.textContaining('Could not load rankings'), findsOneWidget);
    await close(tester, board);
  });

  testWidgets('shows an empty weekly board', (tester) async {
    when(
      () => repository.load('me', weekly: true),
    ).thenAnswer((_) async => const []);
    final board = await pumpCard(tester);

    await tester.tap(find.text('Weekly'));
    await tester.pump();
    await tester.pump();

    expect(find.text('No scores this week yet.'), findsOneWidget);
    await close(tester, board);
  });

  testWidgets('asks a guest to sign in', (tester) async {
    when(() => sync.ownerUid).thenReturn(null);

    final board = await pumpCard(tester);

    expect(
      find.text('Sign in with an account to see the rankings.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Refresh leaderboard'), findsNothing);
    await close(tester, board);
  });
}
