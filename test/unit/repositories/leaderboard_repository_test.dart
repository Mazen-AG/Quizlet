import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/repositories/leaderboard_repository.dart';
import 'package:quizlet/core/leaderboard_week.dart';

void main() {
  late FakeFirebaseFirestore db;
  late LeaderboardRepository repository;
  final now = DateTime(2026, 12, 16, 12);
  final week = leaderboardWeek(now);

  setUp(() {
    db = FakeFirebaseFirestore();
    repository = LeaderboardRepository(db: db);
  });

  Future<void> addGlobal(String uid, int points, {String? nickname}) async {
    await db.doc('global_leaderboard/$uid').set({'points': points});
    if (nickname != null) {
      await db.doc('players/$uid').set({'nickname': nickname});
    }
  }

  test('ranks the global leaderboard from the highest score', () async {
    await addGlobal('a', 100, nickname: 'Alice');
    await addGlobal('b', 300, nickname: 'Bob');
    await addGlobal('c', 200, nickname: 'Cara');

    final rows = await repository.load('a', weekly: false, now: now);

    expect(rows.map((row) => row.name), ['Bob', 'Cara', 'Alice']);
    expect(rows.map((row) => row.rank), [1, 2, 3]);
  });

  test('players with the same score share a rank', () async {
    await addGlobal('a', 300);
    await addGlobal('b', 300);
    await addGlobal('c', 100);

    final rows = await repository.load('a', weekly: false, now: now);

    expect(rows.map((row) => row.rank), [1, 1, 3]);
  });

  test('shows "Player" when someone has no nickname', () async {
    await addGlobal('a', 10);

    final rows = await repository.load('a', weekly: false, now: now);

    expect(rows.single.name, 'Player');
  });

  test('adds your own rank when you are outside the top ten', () async {
    for (var i = 0; i < 12; i++) {
      await addGlobal('p$i', 1000 - i * 10);
    }
    await addGlobal('me', 5, nickname: 'Me');

    final rows = await repository.load('me', weekly: false, now: now);

    expect(rows, hasLength(LeaderboardRepository.limit + 1));
    expect(rows.last.uid, 'me');
    expect(rows.last.name, 'Me');
    expect(rows.last.rank, 13);
  });

  test('reads only this week for the weekly ranking', () async {
    await db.doc('weekly_leaderboards/$week/entries/a').set({'points': 70});
    await db.doc('weekly_leaderboards/2020-01-06/entries/b').set({
      'points': 900,
    });

    final rows = await repository.load('a', weekly: true, now: now);

    expect(rows.map((row) => row.uid), ['a']);
    expect(rows.single.points, 70);
  });
}
