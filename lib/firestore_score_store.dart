import 'package:cloud_firestore/cloud_firestore.dart';

import 'pending_score_store.dart';

class FirestoreScoreStore {
  const FirestoreScoreStore(this._firestore);

  final FirebaseFirestore _firestore;

  Future<void> upload(PendingScore score) {
    final challengeId = score.challengeId;
    return challengeId == null
        ? _uploadSoloScore(score)
        : _uploadChallengeAttempt(score, challengeId);
  }

  Future<void> _uploadSoloScore(PendingScore score) {
    final week = _weekStart(score.completedAt);
    final receipt = _firestore.doc(
      'players/${score.ownerUid}/scores/${score.matchId}',
    );
    final best = _firestore.doc(
      'weekly_leaderboards/$week/entries/${score.ownerUid}',
    );
    final result = {
      'matchId': score.matchId,
      'points': score.points,
      'completedAt': Timestamp.fromDate(score.completedAt),
      'week': week,
    };

    return _firestore.runTransaction<void>((transaction) async {
      if ((await transaction.get(receipt)).exists) return;
      final previousBest =
          (await transaction.get(best)).data()?['points'] as int?;
      transaction.set(receipt, result);
      if (previousBest == null || score.points > previousBest) {
        transaction.set(best, result);
      }
    });
  }

  Future<void> _uploadChallengeAttempt(PendingScore score, String challengeId) {
    final challenge = _firestore.doc('challenges/$challengeId');
    final attempt = challenge.collection('attempts').doc(score.ownerUid);
    return _firestore.runTransaction<void>((transaction) async {
      final details = (await transaction.get(challenge)).data();
      if (details == null ||
          (details['senderUid'] != score.ownerUid &&
              details['recipientUid'] != score.ownerUid)) {
        throw StateError('The player has no access to this challenge.');
      }

      final saved = (await transaction.get(attempt)).data();
      final completedAt = Timestamp.fromDate(score.completedAt);
      if (saved != null) {
        final oldTime = saved['completedAt'] as Timestamp;
        if (saved['matchId'] == score.matchId ||
            oldTime.compareTo(completedAt) < 0 ||
            (oldTime == completedAt &&
                (saved['matchId'] as String).compareTo(score.matchId) <= 0)) {
          return;
        }
      }
      transaction.set(attempt, {
        'matchId': score.matchId,
        'points': score.points,
        'completedAt': completedAt,
      });
    });
  }

  String _weekStart(DateTime playedAt) {
    final day = playedAt.toUtc();
    final monday = DateTime.utc(day.year, day.month, day.day - day.weekday + 1);
    return monday.toIso8601String().split('T').first;
  }
}
