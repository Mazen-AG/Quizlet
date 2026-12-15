import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/app_database.dart';
import '../../models/models.dart';

/// Players, matches, answers and the pending upload queue.
class MatchDao {
  MatchDao(this._db, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final DateTime Function() _clock;

  Future<void> upsertPlayer(PlayerProfile player) {
    return _db.use((db) async {
      final updated = await db.update(
        'players',
        player.toDb(),
        where: 'id = ?',
        whereArgs: [player.id],
      );
      if (updated == 0) {
        await db.insert('players', {
          ...player.toDb(),
          'created_at': _clock().millisecondsSinceEpoch,
        });
      }
    });
  }

  Future<PlayerProfile?> player(String id) {
    return _db.use((db) async {
      final rows = await db.query('players', where: 'id = ?', whereArgs: [id]);
      return rows.isEmpty ? null : PlayerProfile.fromDb(rows.first);
    });
  }

  /// Saves the match, its answers and (optionally) the queued upload in one
  /// transaction: either everything is stored or nothing is.
  Future<void> saveMatch(MatchRecord match, {PendingChange? upload}) {
    return _db.use((db) {
      return db.transaction((txn) async {
        await txn.insert(
          'matches',
          match.toDb(),
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
        final batch = txn.batch();
        for (final answer in match.answers) {
          batch.insert('match_answers', answer.toDb(match.id));
        }
        await batch.commit(noResult: true);
        if (upload != null) {
          await txn.insert(
            'pending_scores',
            upload.toDb(),
            conflictAlgorithm: ConflictAlgorithm.ignore,
          );
        }
      });
    });
  }

  Future<MatchRecord?> match(String id) {
    return _db.use((db) async {
      final rows = await db.query('matches', where: 'id = ?', whereArgs: [id]);
      if (rows.isEmpty) return null;
      final answers = await db.query(
        'match_answers',
        where: 'match_id = ?',
        whereArgs: [id],
        orderBy: 'position',
      );
      return MatchRecord.fromDb(
        rows.first,
        answers.map(AnswerRecord.fromDb).toList(),
      );
    });
  }

  /// Latest matches first; uses idx_matches_player.
  Future<List<MatchRecord>> history(String playerId, {int limit = 50}) {
    return _db.use((db) async {
      final rows = await db.query(
        'matches',
        where: 'player_id = ?',
        whereArgs: [playerId],
        orderBy: 'finished_at DESC',
        limit: limit,
      );
      return rows.map((row) => MatchRecord.fromDb(row)).toList();
    });
  }

  /// Correct answers per category for the accuracy chart. One grouped query
  /// instead of loading every answer.
  Future<List<CategoryAccuracy>> accuracyByCategory(String playerId) {
    return _db.use((db) async {
      final rows = await db.rawQuery(
        '''
        SELECT m.category_name AS category,
               SUM(a.is_correct) AS correct,
               COUNT(*) AS answered
        FROM matches m
        JOIN match_answers a ON a.match_id = m.id
        WHERE m.player_id = ?
        GROUP BY m.category_name
        ORDER BY answered DESC
        ''',
        [playerId],
      );
      return [
        for (final row in rows)
          CategoryAccuracy(
            categoryName: row['category'] as String,
            correct: (row['correct'] as int?) ?? 0,
            answered: row['answered'] as int,
          ),
      ];
    });
  }

  /// Days (local midnight) on which the player finished at least one game.
  Future<List<DateTime>> playedDays(String playerId, {int limit = 60}) {
    return _db.use((db) async {
      final rows = await db.rawQuery(
        '''
        SELECT DISTINCT date(finished_at / 1000, 'unixepoch', 'localtime') AS day
        FROM matches WHERE player_id = ?
        ORDER BY day DESC LIMIT ?
        ''',
        [playerId, limit],
      );
      return [for (final row in rows) DateTime.parse(row['day'] as String)];
    });
  }

  Future<bool> playedDailyOn(String playerId, DateTime day) {
    return _db.use((db) async {
      final start = DateTime(day.year, day.month, day.day);
      final end = start.add(const Duration(days: 1));
      final rows = await db.query(
        'matches',
        columns: ['id'],
        where:
            'player_id = ? AND mode = ? AND finished_at >= ? AND finished_at < ?',
        whereArgs: [
          playerId,
          GameMode.daily.name,
          start.millisecondsSinceEpoch,
          end.millisecondsSinceEpoch,
        ],
        limit: 1,
      );
      return rows.isNotEmpty;
    });
  }

  /// Whether this player already finished this challenge on this device.
  Future<bool> hasPlayedChallenge(String playerId, String challengeId) {
    return _db.use((db) async {
      final rows = await db.query(
        'matches',
        columns: ['id'],
        where: 'player_id = ? AND challenge_id = ?',
        whereArgs: [playerId, challengeId],
        limit: 1,
      );
      return rows.isNotEmpty;
    });
  }

  // ---- pending queue -------------------------------------------------------

  Future<void> enqueue(PendingChange change) {
    return _db.use((db) async {
      await db.insert(
        'pending_scores',
        change.toDb(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
  }

  Future<List<PendingChange>> pending() {
    return _db.use((db) async {
      final rows = await db.query('pending_scores', orderBy: 'created_at');
      return rows.map(PendingChange.fromDb).toList();
    });
  }

  Future<int> pendingCount() {
    return _db.use((db) async {
      final rows = await db.rawQuery(
        'SELECT COUNT(*) AS n FROM pending_scores',
      );
      return (rows.first['n'] as int?) ?? 0;
    });
  }

  Future<void> removePending(String id) {
    return _db.use((db) async {
      await db.delete('pending_scores', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> markPendingFailed(String id, String error) {
    return _db.use((db) async {
      await db.rawUpdate(
        'UPDATE pending_scores SET attempts = attempts + 1, last_error = ? WHERE id = ?',
        [error, id],
      );
    });
  }
}
