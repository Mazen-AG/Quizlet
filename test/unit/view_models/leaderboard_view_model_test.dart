import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quizlet/repositories/leaderboard_repository.dart';
import 'package:quizlet/view_models/leaderboard_view_model.dart';
import 'package:quizlet/view_models/score_sync_controller.dart';

import '../../helpers/settle.dart';

class MockScoreSync extends Mock implements ScoreSyncController {}

class MockLeaderboardRepository extends Mock implements LeaderboardRepository {}

const global = [
  RankedPlayer('a', 'Alice', 300, 1),
  RankedPlayer('me', 'Me', 200, 2),
];
const weekly = [RankedPlayer('me', 'Me', 90, 1)];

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

  test('loads the global ranking when created', () async {
    final model = LeaderboardViewModel(sync, repository: repository);
    await settle();

    expect(model.players, global);
    expect(model.loading, isFalse);
    expect(model.failed, isFalse);
    expect(model.worldRank?.rank, 2);
    expect(model.total, 200);
    model.dispose();
  });

  test('switches to the weekly ranking', () async {
    final model = LeaderboardViewModel(sync, repository: repository);
    await settle();

    model.select(true);
    await settle();

    expect(model.weekly, isTrue);
    expect(model.players, weekly);
    // The global total stays loaded and is not fetched again.
    expect(model.total, 200);
    verify(() => repository.load('me', weekly: false)).called(1);
    model.dispose();
  });

  test('reports a failed load', () async {
    when(
      () => repository.load('me', weekly: false),
    ).thenAnswer((_) async => throw Exception('offline'));

    final model = LeaderboardViewModel(sync, repository: repository);
    await settle();

    expect(model.failed, isTrue);
    expect(model.loading, isFalse);
    model.dispose();
  });

  test('notifies listeners while loading and when done', () async {
    final model = LeaderboardViewModel(sync, repository: repository);
    final states = <bool>[];
    model.addListener(() => states.add(model.loading));

    await model.refresh();

    expect(states, [true, false]);
    model.dispose();
  });

  test('reloads after queued scores finish uploading', () async {
    when(() => sync.pendingCount).thenReturn(1);
    final model = LeaderboardViewModel(sync, repository: repository);
    await settle();
    final listener =
        verify(() => sync.addListener(captureAny())).captured.single
            as VoidCallback;

    when(() => sync.pendingCount).thenReturn(0);
    listener();
    await settle();

    verify(() => repository.load('me', weekly: false)).called(2);
    model.dispose();
  });

  test('does nothing for a guest without an account', () async {
    when(() => sync.ownerUid).thenReturn(null);

    final model = LeaderboardViewModel(sync, repository: repository);
    await model.refresh();

    verifyNever(() => repository.load(any(), weekly: any(named: 'weekly')));
    model.dispose();
  });

  test('stops listening to uploads when disposed', () {
    final model = LeaderboardViewModel(sync, repository: repository);
    model.dispose();

    verify(() => sync.removeListener(any())).called(1);
  });
}
