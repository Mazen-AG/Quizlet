import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/data/firebase/firestore_score_store.dart';
import 'package:quizlet/core/leaderboard_week.dart';
import 'package:quizlet/data/local/pending_score_store.dart';

PendingScore score(
  String matchId,
  int points, {
  DateTime? at,
  String? challengeId,
  String owner = 'me',
}) => PendingScore(
  matchId: matchId,
  ownerUid: owner,
  points: points,
  completedAt: at ?? DateTime.utc(2026, 12, 16, 10),
  challengeId: challengeId,
);

void main() {
  late FakeFirebaseFirestore db;
  late FirestoreScoreStore store;
  final week = leaderboardWeek(DateTime.utc(2026, 12, 16, 10));

  Future<int?> points(String path) async =>
      (await db.doc(path).get()).data()?['points'] as int?;

  setUp(() {
    db = FakeFirebaseFirestore();
    store = FirestoreScoreStore(db);
  });

  group('solo scores', () {
    test('adds the points to the global and weekly leaderboards', () async {
      await store.upload(score('m1', 40));

      expect(await points('global_leaderboard/me'), 40);
      expect(await points('weekly_leaderboards/$week/entries/me'), 40);
      expect(await points('players/me/scores/m1'), 40);
    });

    test('adds up the global total of several matches', () async {
      await store.upload(score('m1', 40));
      await store.upload(score('m2', 25));

      expect(await points('global_leaderboard/me'), 65);
    });

    test('a retried upload of the same match does not count twice', () async {
      await store.upload(score('m1', 40));
      await store.upload(score('m1', 40));

      expect(await points('global_leaderboard/me'), 40);
    });

    test('keeps the best weekly score, not the latest', () async {
      await store.upload(score('m1', 70));
      await store.upload(score('m2', 30));

      expect(await points('weekly_leaderboards/$week/entries/me'), 70);

      await store.upload(score('m3', 90));
      expect(await points('weekly_leaderboards/$week/entries/me'), 90);
    });
  });

  group('challenge attempts', () {
    setUp(() async {
      await db.doc('challenges/c1').set({
        'senderUid': 'me',
        'recipientUid': 'friend',
      });
    });

    test('saves the attempt without touching the leaderboards', () async {
      await store.upload(score('m1', 50, challengeId: 'c1'));

      expect(await points('challenges/c1/attempts/me'), 50);
      expect(await points('global_leaderboard/me'), isNull);
    });

    test('only the first completed attempt counts', () async {
      await store.upload(
        score('m1', 20, challengeId: 'c1', at: DateTime.utc(2026, 12, 16, 9)),
      );
      await store.upload(
        score('m2', 80, challengeId: 'c1', at: DateTime.utc(2026, 12, 16, 11)),
      );

      expect(await points('challenges/c1/attempts/me'), 20);
    });

    test('an earlier attempt uploaded late replaces a later one', () async {
      await store.upload(
        score('m2', 80, challengeId: 'c1', at: DateTime.utc(2026, 12, 16, 11)),
      );
      await store.upload(
        score('m1', 20, challengeId: 'c1', at: DateTime.utc(2026, 12, 16, 9)),
      );

      expect(await points('challenges/c1/attempts/me'), 20);
    });

    test('rejects a player who is not part of the challenge', () async {
      await expectLater(
        store.upload(score('m1', 50, challengeId: 'c1', owner: 'stranger')),
        throwsA(isA<StateError>()),
      );
      expect(
        (await db.doc('challenges/c1/attempts/stranger').get()).exists,
        isFalse,
      );
    });

    test('rejects a challenge that does not exist', () async {
      await expectLater(
        store.upload(score('m1', 50, challengeId: 'missing')),
        throwsA(isA<StateError>()),
      );
    });
  });

  test('stores the completion time as a timestamp', () async {
    await store.upload(score('m1', 40));

    final saved = (await db.doc('players/me/scores/m1').get()).data()!;
    expect(saved['completedAt'], isA<Timestamp>());
    expect(saved['week'], week);
  });
}
