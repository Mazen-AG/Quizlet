import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/leaderboard_week.dart';
import '../local/pending_score_store.dart';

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
    final week = leaderboardWeek(score.completedAt);
    final global = _firestore.doc('global_leaderboard/${score.ownerUid}');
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
      final total = (await transaction.get(global)).data()?['points'] as int?;
      final previousBest =
          (await transaction.get(best)).data()?['points'] as int?;

      // Retrying a match must never add its points a second time.
      transaction.set(receipt, result);
      transaction.set(global, {
        'matchId': score.matchId,
        'points': (total ?? 0) + score.points,
      });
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
}
