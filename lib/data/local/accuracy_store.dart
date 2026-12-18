import 'quiz_database.dart';

/// Correct answers out of all answers, for one category or one match.
class AccuracyPoint {
  const AccuracyPoint({
    required this.label,
    required this.correct,
    required this.total,
  });

  final String label;
  final int correct;
  final int total;

  double get ratio => total == 0 ? 0 : correct / total;
  int get percent => (ratio * 100).round();
}

/// The data behind the accuracy charts on the profile.
class AccuracyStats {
  const AccuracyStats({
    required this.byCategory,
    required this.recentMatches,
    required this.outcomes,
  });

  static const empty = AccuracyStats(
    byCategory: [],
    recentMatches: [],
    outcomes: {},
  );

  /// Categories with the most answers first.
  final List<AccuracyPoint> byCategory;

  /// The latest solo matches, oldest first, for the trend line.
  final List<AccuracyPoint> recentMatches;

  /// How many answers were correct, incorrect, skipped or timed out.
  final Map<String, int> outcomes;

  int get totalAnswers => outcomes.values.fold(0, (sum, n) => sum + n);
  int get correctAnswers => outcomes['correct'] ?? 0;
  bool get isEmpty => totalAnswers == 0;

  int get overallPercent =>
      isEmpty ? 0 : (correctAnswers * 100 / totalAnswers).round();
}

/// Reads accuracy from the match_answers table. Only solo rounds count,
/// because in pass-and-play the answers belong to several people.
class AccuracyStore {
  static const _soloMatches = '''
    m.owner_uid = ?
    AND NOT EXISTS (
      SELECT 1 FROM match_players AS p
      WHERE p.match_id = m.id AND p.player_index > 0
    )
  ''';

  Future<AccuracyStats> load(
    String ownerUid, {
    int categories = 6,
    int matches = 10,
  }) async {
    final db = await QuizDatabase.open();
    final categoryRows = await db.rawQuery(
      '''
      SELECT m.category AS label, COUNT(*) AS total,
             SUM(a.outcome = 'correct') AS correct
      FROM matches AS m
      JOIN match_answers AS a ON a.match_id = m.id
      WHERE $_soloMatches
      GROUP BY m.category
      ORDER BY total DESC, m.category
      LIMIT ?
    ''',
      [ownerUid, categories],
    );
    final matchRows = await db.rawQuery(
      '''
      SELECT m.id, m.played_at, COUNT(*) AS total,
             SUM(a.outcome = 'correct') AS correct
      FROM matches AS m
      JOIN match_answers AS a ON a.match_id = m.id
      WHERE $_soloMatches
      GROUP BY m.id
      ORDER BY m.played_at DESC, m.id DESC
      LIMIT ?
    ''',
      [ownerUid, matches],
    );
    final outcomeRows = await db.rawQuery(
      '''
      SELECT a.outcome, COUNT(*) AS total
      FROM matches AS m
      JOIN match_answers AS a ON a.match_id = m.id
      WHERE $_soloMatches
      GROUP BY a.outcome
    ''',
      [ownerUid],
    );

    return AccuracyStats(
      byCategory: [
        for (final row in categoryRows)
          AccuracyPoint(
            label: row['label'] as String,
            correct: (row['correct'] as int?) ?? 0,
            total: row['total'] as int,
          ),
      ],
      recentMatches: [
        for (final row in matchRows.reversed)
          AccuracyPoint(
            label: _shortDate(row['played_at'] as int),
            correct: (row['correct'] as int?) ?? 0,
            total: row['total'] as int,
          ),
      ],
      outcomes: {
        for (final row in outcomeRows)
          row['outcome'] as String: row['total'] as int,
      },
    );
  }

  static String _shortDate(int millis) {
    final date = DateTime.fromMillisecondsSinceEpoch(millis);
    return '${date.day}/${date.month}';
  }
}
