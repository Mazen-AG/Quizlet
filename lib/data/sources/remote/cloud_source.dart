import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/game/week.dart';
import '../../../core/network/app_exception.dart';
import '../../models/models.dart';

/// A finished game's score, as uploaded to the leaderboards.
class ScoreUpload {
  const ScoreUpload({
    required this.matchId,
    required this.playerId,
    required this.nickname,
    required this.score,
    required this.finishedAt,
  });

  factory ScoreUpload.fromMap(Map<String, dynamic> map) => ScoreUpload(
    matchId: map['match_id'] as String,
    playerId: map['player_id'] as String,
    nickname: map['nickname'] as String,
    score: map['score'] as int,
    finishedAt: DateTime.fromMillisecondsSinceEpoch(map['finished_at'] as int),
  );

  final String matchId;
  final String playerId;
  final String nickname;
  final int score;
  final DateTime finishedAt;

  String get weekId => isoWeekId(finishedAt);

  Map<String, dynamic> toMap() => {
    'match_id': matchId,
    'player_id': playerId,
    'nickname': nickname,
    'score': score,
    'finished_at': finishedAt.millisecondsSinceEpoch,
  };
}

/// Shared online data. Implemented by Cloud Firestore in the app and by an
/// in-memory fake in tests.
abstract class CloudSource {
  bool get isAvailable;

  /// Claims a nickname for [uid]. Fails if another player already has it.
  Future<void> reserveNickname(String uid, String nickname);
  Future<void> savePlayer(String uid, String nickname, String? email);
  Future<String?> nicknameOf(String uid);
  Future<String?> playerIdForNickname(String nickname);

  /// Uploads a score. Returns false when this match was already counted.
  Future<bool> uploadScore(ScoreUpload upload);
  Future<List<LeaderboardEntry>> globalLeaderboard({int limit = 50});
  Future<List<LeaderboardEntry>> weeklyLeaderboard(
    String weekId, {
    int limit = 50,
  });

  Future<void> createChallenge(Challenge challenge);

  /// Records an attempt. Returns false when the player already had one,
  /// because only the first completed attempt counts.
  Future<bool> submitChallengeAttempt(
    String challengeId,
    ChallengeAttempt attempt,
  );
  Future<List<Challenge>> challengesFor(String uid);

  /// Uploads a pack. Returns false when the cloud copy is newer.
  Future<bool> upsertPack(QuestionPack pack);
  Future<QuestionPack?> packByShareCode(String code);
}

/// [CloudSource] backed by Cloud Firestore.
///
/// Collections:
/// * `players/{uid}` – profile
/// * `nicknames/{lowercase nickname}` – `{uid}`, keeps nicknames unique
/// * `scores/{matchId}` – one document per counted match (idempotency key)
/// * `leaderboard_global/{uid}` – running total
/// * `leaderboard_weekly/{weekId}/players/{uid}` – best score of the week
/// * `challenges/{id}` – exact question set and attempts
/// * `packs/{id}` – shared question packs
class FirestoreCloudSource implements CloudSource {
  FirestoreCloudSource([FirebaseFirestore? firestore])
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  @override
  bool get isAvailable => true;

  @override
  Future<void> reserveNickname(String uid, String nickname) {
    final ref = _db.collection('nicknames').doc(nickname.trim().toLowerCase());
    return _guard(() {
      return _db.runTransaction((txn) async {
        final snapshot = await txn.get(ref);
        final owner = snapshot.data()?['uid'];
        if (owner != null && owner != uid) {
          throw const ValidationException('That nickname is already taken.');
        }
        txn.set(ref, {'uid': uid});
      });
    });
  }

  @override
  Future<void> savePlayer(String uid, String nickname, String? email) {
    return _guard(() {
      return _db.collection('players').doc(uid).set({
        'nickname': nickname,
        'email': email,
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    });
  }

  @override
  Future<String?> nicknameOf(String uid) {
    return _guard(() async {
      final doc = await _db.collection('players').doc(uid).get();
      return doc.data()?['nickname'] as String?;
    });
  }

  @override
  Future<String?> playerIdForNickname(String nickname) {
    return _guard(() async {
      final doc = await _db
          .collection('nicknames')
          .doc(nickname.trim().toLowerCase())
          .get();
      return doc.data()?['uid'] as String?;
    });
  }

  /// Conflict strategy for scores:
  /// * the match id (made on the device) is the document id in `scores`, and
  ///   the transaction does nothing if it already exists, so an upload that
  ///   is retried after a lost connection is never counted twice;
  /// * the weekly entry keeps the higher of the old and new score.
  @override
  Future<bool> uploadScore(ScoreUpload upload) {
    final scoreRef = _db.collection('scores').doc(upload.matchId);
    final globalRef = _db.collection('leaderboard_global').doc(upload.playerId);
    final weeklyRef = _db
        .collection('leaderboard_weekly')
        .doc(upload.weekId)
        .collection('players')
        .doc(upload.playerId);

    return _guard(() {
      return _db.runTransaction((txn) async {
        final existing = await txn.get(scoreRef);
        if (existing.exists) return false;
        final weekly = await txn.get(weeklyRef);
        final global = await txn.get(globalRef);

        txn.set(scoreRef, upload.toMap());
        txn.set(globalRef, {
          'nickname': upload.nickname,
          'score': ((global.data()?['score'] as int?) ?? 0) + upload.score,
          'updated_at': upload.finishedAt.millisecondsSinceEpoch,
        });
        final best = (weekly.data()?['score'] as int?) ?? 0;
        if (upload.score > best) {
          txn.set(weeklyRef, {
            'nickname': upload.nickname,
            'score': upload.score,
            'updated_at': upload.finishedAt.millisecondsSinceEpoch,
          });
        }
        return true;
      });
    });
  }

  List<LeaderboardEntry> _ranked(QuerySnapshot<Map<String, dynamic>> query) {
    return [
      for (var index = 0; index < query.docs.length; index++)
        LeaderboardEntry(
          playerId: query.docs[index].id,
          nickname: query.docs[index].data()['nickname'] as String? ?? '?',
          score: query.docs[index].data()['score'] as int? ?? 0,
          rank: index + 1,
        ),
    ];
  }

  @override
  Future<List<LeaderboardEntry>> globalLeaderboard({int limit = 50}) {
    return _guard(() async {
      final query = await _db
          .collection('leaderboard_global')
          .orderBy('score', descending: true)
          .limit(limit)
          .get();
      return _ranked(query);
    });
  }

  @override
  Future<List<LeaderboardEntry>> weeklyLeaderboard(
    String weekId, {
    int limit = 50,
  }) {
    return _guard(() async {
      final query = await _db
          .collection('leaderboard_weekly')
          .doc(weekId)
          .collection('players')
          .orderBy('score', descending: true)
          .limit(limit)
          .get();
      return _ranked(query);
    });
  }

  @override
  Future<void> createChallenge(Challenge challenge) {
    return _guard(() {
      return _db
          .collection('challenges')
          .doc(challenge.id)
          .set(challenge.toMap());
    });
  }

  /// Only the first completed attempt counts: the transaction refuses to
  /// overwrite an attempt that is already stored for this player.
  @override
  Future<bool> submitChallengeAttempt(
    String challengeId,
    ChallengeAttempt attempt,
  ) {
    final ref = _db.collection('challenges').doc(challengeId);
    return _guard(() {
      return _db.runTransaction((txn) async {
        final snapshot = await txn.get(ref);
        if (!snapshot.exists) return false;
        final attempts = Map<String, dynamic>.from(
          (snapshot.data()?['attempts'] as Map?) ?? const {},
        );
        if (attempts.containsKey(attempt.playerId)) return false;
        txn.update(ref, {'attempts.${attempt.playerId}': attempt.toMap()});
        return true;
      });
    });
  }

  @override
  Future<List<Challenge>> challengesFor(String uid) {
    return _guard(() async {
      final collection = _db.collection('challenges');
      final results = await Future.wait([
        collection.where('from_id', isEqualTo: uid).limit(30).get(),
        collection.where('to_id', isEqualTo: uid).limit(30).get(),
      ]);
      final challenges = [
        for (final query in results)
          for (final doc in query.docs) Challenge.fromMap(doc.data()),
      ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return challenges;
    });
  }

  /// Conflict strategy for packs: last writer wins, by `updated_at`. An
  /// older offline edit does not overwrite a newer cloud version.
  @override
  Future<bool> upsertPack(QuestionPack pack) {
    final ref = _db.collection('packs').doc(pack.id);
    return _guard(() {
      return _db.runTransaction((txn) async {
        final snapshot = await txn.get(ref);
        final cloudUpdated = snapshot.data()?['updated_at'] as int? ?? 0;
        if (cloudUpdated > pack.updatedAt.millisecondsSinceEpoch) return false;
        txn.set(ref, pack.toMap());
        return true;
      });
    });
  }

  @override
  Future<QuestionPack?> packByShareCode(String code) {
    return _guard(() async {
      final query = await _db
          .collection('packs')
          .where('share_code', isEqualTo: code.trim().toUpperCase())
          .limit(1)
          .get();
      if (query.docs.isEmpty) return null;
      return QuestionPack.fromMap(query.docs.first.data());
    });
  }

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on AppException {
      rethrow;
    } on FirebaseException catch (error) {
      if (error.code == 'unavailable' || error.code == 'deadline-exceeded') {
        throw const OfflineException('You are offline. It will be sent later.');
      }
      if (error.code == 'permission-denied') {
        throw const CloudUnavailableException(
          'The server refused the request. Check the Firestore rules.',
        );
      }
      throw CloudUnavailableException(error.message ?? error.code);
    }
  }
}

/// Used when Firebase is not configured.
class UnavailableCloudSource implements CloudSource {
  @override
  bool get isAvailable => false;

  Never _fail() => throw const CloudUnavailableException();

  @override
  Future<void> reserveNickname(String uid, String nickname) async => _fail();
  @override
  Future<void> savePlayer(String uid, String nickname, String? email) async =>
      _fail();
  @override
  Future<String?> nicknameOf(String uid) async => _fail();
  @override
  Future<String?> playerIdForNickname(String nickname) async => _fail();
  @override
  Future<bool> uploadScore(ScoreUpload upload) async => _fail();
  @override
  Future<List<LeaderboardEntry>> globalLeaderboard({int limit = 50}) async =>
      _fail();
  @override
  Future<List<LeaderboardEntry>> weeklyLeaderboard(
    String weekId, {
    int limit = 50,
  }) async => _fail();
  @override
  Future<void> createChallenge(Challenge challenge) async => _fail();
  @override
  Future<bool> submitChallengeAttempt(
    String challengeId,
    ChallengeAttempt attempt,
  ) async => _fail();
  @override
  Future<List<Challenge>> challengesFor(String uid) async => _fail();
  @override
  Future<bool> upsertPack(QuestionPack pack) async => _fail();
  @override
  Future<QuestionPack?> packByShareCode(String code) async => _fail();
}
