import 'dart:math';

import 'package:uuid/uuid.dart';

import '../../core/game/week.dart';
import '../../core/network/app_exception.dart';
import '../models/models.dart';
import '../sources/local/match_dao.dart';
import '../sources/local/pack_dao.dart';
import '../sources/remote/cloud_source.dart';

/// Global and weekly leaderboards.
class LeaderboardRepository {
  LeaderboardRepository(this._cloud, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final CloudSource _cloud;
  final DateTime Function() _clock;

  Future<List<LeaderboardEntry>> global() => _cloud.globalLeaderboard();

  Future<List<LeaderboardEntry>> weekly() =>
      _cloud.weeklyLeaderboard(isoWeekId(_clock()));
}

/// Friend challenges.
class ChallengeRepository {
  ChallengeRepository(this._cloud, {DateTime Function()? clock, Uuid? uuid})
    : _clock = clock ?? DateTime.now,
      _uuid = uuid ?? const Uuid();

  final CloudSource _cloud;
  final DateTime Function() _clock;
  final Uuid _uuid;

  /// Sends the exact [questions] to the player with [friendNickname].
  Future<Challenge> send({
    required PlayerProfile from,
    required String friendNickname,
    required String categoryName,
    required List<TriviaQuestion> questions,
  }) async {
    if (from.isGuest) {
      throw const AuthException('Sign in to challenge a friend.');
    }
    final friendId = await _cloud.playerIdForNickname(friendNickname);
    if (friendId == null) {
      throw const ValidationException('No player has that nickname.');
    }
    if (friendId == from.id) {
      throw const ValidationException('You cannot challenge yourself.');
    }
    final challenge = Challenge(
      id: _uuid.v4(),
      fromId: from.id,
      fromNickname: from.nickname,
      toId: friendId,
      toNickname: friendNickname.trim(),
      categoryName: categoryName,
      questions: questions,
      createdAt: _clock(),
    );
    await _cloud.createChallenge(challenge);
    return challenge;
  }

  Future<List<Challenge>> forPlayer(String playerId) =>
      _cloud.challengesFor(playerId);
}

/// Custom question packs: saved locally, shared through Firestore.
class PackRepository {
  PackRepository({
    required PackDao dao,
    required MatchDao queue,
    required CloudSource cloud,
    DateTime Function()? clock,
    Uuid? uuid,
    Random? random,
  }) : _dao = dao,
       _queue = queue,
       _cloud = cloud,
       _clock = clock ?? DateTime.now,
       _uuid = uuid ?? const Uuid(),
       _random = random ?? Random.secure();

  final PackDao _dao;
  final MatchDao _queue;
  final CloudSource _cloud;
  final DateTime Function() _clock;
  final Uuid _uuid;
  final Random _random;

  String newId() => _uuid.v4();

  Future<List<QuestionPack>> all() => _dao.all();

  Future<QuestionPack?> byId(String id) => _dao.byId(id);

  /// Saves locally. A pack that is already shared is also queued for upload
  /// so offline edits reach other players later.
  Future<QuestionPack> save(QuestionPack pack) async {
    final saved = pack.copyWith(updatedAt: _clock());
    await _dao.save(saved);
    if (saved.isShared) await _queueUpload(saved);
    return saved;
  }

  Future<void> delete(String id) => _dao.delete(id);

  /// Gives the pack a share code and queues it for upload.
  Future<QuestionPack> share(QuestionPack pack) async {
    final shared = pack.copyWith(
      shareCode: pack.shareCode ?? _newShareCode(),
      updatedAt: _clock(),
    );
    await _dao.save(shared);
    await _queueUpload(shared);
    return shared;
  }

  /// Downloads a shared pack by its code and keeps a local copy.
  Future<QuestionPack> import(String code) async {
    final pack = await _cloud.packByShareCode(code);
    if (pack == null) {
      throw const ValidationException('No pack has that share code.');
    }
    await _dao.save(pack);
    return pack;
  }

  Future<void> _queueUpload(QuestionPack pack) {
    return _queue.enqueue(
      PendingChange(
        id: 'pack:${pack.id}',
        kind: PendingKind.packUpsert,
        createdAt: _clock(),
        payload: pack.toMap(),
      ),
    );
  }

  /// Six characters without look-alikes (no 0/O, 1/I).
  String _newShareCode() {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(
      6,
      (_) => alphabet[_random.nextInt(alphabet.length)],
    ).join();
  }
}
