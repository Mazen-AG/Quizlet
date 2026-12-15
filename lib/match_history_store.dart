
import 'match_result.dart';
import 'quiz_database.dart';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'match_result.dart';


class MatchHistoryStore {
  MatchHistoryStore._();

  static final instance = MatchHistoryStore._();

  Future<void> save(
    MatchResult match, {
    String? ownerUid,
    String? challengeId,
  }) async {
    final db = await QuizDatabase.open();
    await db.transaction((transaction) async {
      // Repeating a save should keep the original match and its answers.
      final existing = await transaction.query(
        'matches',
        columns: ['id'],
        where: 'id = ?',
        whereArgs: [match.id],
      );
      if (existing.isNotEmpty) return;

      final batch = transaction.batch();
      batch.insert('matches', {
        'id': match.id,
        'played_at': match.playedAt.millisecondsSinceEpoch,
        'category': match.category,
        'difficulty': match.difficulty,
        'is_sample': match.isSample ? 1 : 0,
      });
      for (var index = 0; index < match.players.length; index++) {
        final player = match.players[index];
        batch.insert('match_players', {
          'match_id': match.id,
          'player_index': index,
          'name': player.name,
          'score': player.score,
        });
      }
      for (var index = 0; index < match.answers.length; index++) {
        final answer = match.answers[index];
        batch.insert('match_answers', {
          'match_id': match.id,
          'question_index': index,
          'player_index': answer.playerIndex,
          'question': answer.question,
          'selected_answer': answer.selectedAnswer,
          'correct_answer': answer.correctAnswer,
          'outcome': answer.outcome.name,
          'seconds': answer.seconds,
        });
      }
      // Only authenticated solo rounds have a score owner.
      if (ownerUid != null && !match.isSample && match.players.length == 1) {
        batch.rawInsert(
          'INSERT OR IGNORE INTO players (uid, is_guest) VALUES (?, 0)',
          [ownerUid],
        );
        batch.insert('pending_scores', {
          'match_id': match.id,
          'player_index': 0,
          'owner_uid': ownerUid,
          'challenge_id': challengeId,
        });
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<MatchSummary>> loadHistory() async {
    final db = await QuizDatabase.open();
    final rows = await db.rawQuery('''
      SELECT m.id, m.played_at, m.category, m.is_sample,
             COUNT(*) AS players, SUM(p.score) AS score
      FROM matches AS m
      JOIN match_players AS p ON p.match_id = m.id
      GROUP BY m.id
      ORDER BY m.played_at DESC, m.id DESC
    ''');
    return [
      for (final row in rows)
        MatchSummary(
          id: row['id'] as String,
          playedAt: DateTime.fromMillisecondsSinceEpoch(
            row['played_at'] as int,
          ),
          category: row['category'] as String,
          playerCount: row['players'] as int,
          score: row['score'] as int,
          isSample: row['is_sample'] == 1,
        ),
    ];
  }

  Future<MatchResult> loadMatch(String id) async {
    final db = await QuizDatabase.open();
    final matches = await db.query('matches', where: 'id = ?', whereArgs: [id]);
    if (matches.isEmpty) throw StateError('Match history entry is missing');
    final match = matches.single;
    final players = await db.query(
      'match_players',
      where: 'match_id = ?',
      whereArgs: [id],
      orderBy: 'player_index',
    );
    final answers = await db.query(
      'match_answers',
      where: 'match_id = ?',
      whereArgs: [id],
      orderBy: 'question_index',
    );
    return MatchResult(
      id: id,
      playedAt: DateTime.fromMillisecondsSinceEpoch(match['played_at'] as int),
      category: match['category'] as String,
      difficulty: match['difficulty'] as String,
      isSample: match['is_sample'] == 1,
      players: [
        for (final player in players)
          MatchPlayer(
            name: player['name'] as String,
            score: player['score'] as int,
          ),
      ],
      answers: [
        for (final answer in answers)
          MatchAnswer(
            playerIndex: answer['player_index'] as int,
            question: answer['question'] as String,
            selectedAnswer: answer['selected_answer'] as String?,
            correctAnswer: answer['correct_answer'] as String,
            outcome: AnswerOutcome.values.byName(answer['outcome'] as String),
            seconds: answer['seconds'] as int,
          ),
      ],
    );
  }
}
