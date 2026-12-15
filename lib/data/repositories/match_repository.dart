import '../../core/game/streak.dart';
import '../models/models.dart';
import '../sources/local/match_dao.dart';
import '../sources/remote/cloud_source.dart';

/// Match history, stats, and queueing results for upload.
class MatchRepository {
  MatchRepository(this._dao, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final MatchDao _dao;
  final DateTime Function() _clock;

  /// Saves the match locally and, for signed-in players, queues the upload
  /// in the same transaction. The sync service sends it when online.
  Future<void> save(MatchRecord match, PlayerProfile player) {
    PendingChange? upload;
    if (!player.isGuest && match.countsForLeaderboard) {
      upload = PendingChange(
        id: match.id,
        kind: PendingKind.score,
        createdAt: _clock(),
        payload: ScoreUpload(
          matchId: match.id,
          playerId: player.id,
          nickname: player.nickname,
          score: match.totalScore,
          finishedAt: match.finishedAt,
        ).toMap(),
      );
    } else if (!player.isGuest && match.challengeId != null) {
      upload = PendingChange(
        // One queue entry per challenge and player.
        id: 'challenge:${match.challengeId}:${player.id}',
        kind: PendingKind.challengeResult,
        createdAt: _clock(),
        payload: {
          'challenge_id': match.challengeId,
          'attempt': ChallengeAttempt(
            playerId: player.id,
            nickname: player.nickname,
            score: match.totalScore,
            correctCount: match.correctCount,
            durationMs: match.durationMs,
          ).toMap(),
        },
      );
    }
    return _dao.saveMatch(match, upload: upload);
  }

  Future<MatchRecord?> byId(String id) => _dao.match(id);

  Future<List<MatchRecord>> history(String playerId) => _dao.history(playerId);

  Future<List<CategoryAccuracy>> accuracy(String playerId) =>
      _dao.accuracyByCategory(playerId);

  Future<int> streak(String playerId) async =>
      currentStreak(await _dao.playedDays(playerId), _clock());

  Future<bool> playedDailyToday(String playerId) =>
      _dao.playedDailyOn(playerId, _clock());

  Future<bool> hasPlayedChallenge(String playerId, String challengeId) =>
      _dao.hasPlayedChallenge(playerId, challengeId);
}
