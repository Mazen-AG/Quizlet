import 'quiz_database.dart';

class PendingScore {
  const PendingScore({
    required this.matchId,
    required this.ownerUid,
    required this.points,
    required this.completedAt,
    this.challengeId,
  });

  final String matchId;
  final String ownerUid;
  final int points;
  final DateTime completedAt;
  final String? challengeId;
}

class PendingScoreStore {
  Future<List<PendingScore>> load(String ownerUid) async {
    final db = await QuizDatabase.open();
    final rows = await db.rawQuery(
      '''
      SELECT q.match_id, q.challenge_id, p.score, m.played_at
      FROM pending_scores AS q
      JOIN match_players AS p USING (match_id, player_index)
      JOIN matches AS m ON m.id = q.match_id
      WHERE q.owner_uid = ?
      ORDER BY m.played_at, q.match_id
    ''',
      [ownerUid],
    );
    return [
      for (final row in rows)
        PendingScore(
          matchId: row['match_id'] as String,
          ownerUid: ownerUid,
          points: row['score'] as int,
          completedAt: DateTime.fromMillisecondsSinceEpoch(
            row['played_at'] as int,
            isUtc: true,
          ),
          challengeId: row['challenge_id'] as String?,
        ),
    ];
  }

  Future<void> remove(PendingScore score) async {
    final db = await QuizDatabase.open();
    await db.delete(
      'pending_scores',
      where: 'match_id = ? AND owner_uid = ?',
      whereArgs: [score.matchId, score.ownerUid],
    );
  }
}
