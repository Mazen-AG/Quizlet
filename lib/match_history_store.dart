import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import 'match_result.dart';

class MatchHistoryStore {
  MatchHistoryStore._();

  static final instance = MatchHistoryStore._();
  Future<Database>? _opening;

  Future<Database> _database() async {
    final opening = _opening ??= _open();
    try {
      return await opening;
    } catch (_) {
      if (identical(_opening, opening)) _opening = null;
      rethrow;
    }
  }

  Future<Database> _open() async {
    return openDatabase(
      path.join(await getDatabasesPath(), 'quizlet.db'),
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE matches (
            id TEXT PRIMARY KEY NOT NULL,
            played_at INTEGER NOT NULL,
            category TEXT NOT NULL,
            difficulty TEXT NOT NULL,
            is_sample INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE match_players (
            match_id TEXT NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
            player_index INTEGER NOT NULL,
            name TEXT NOT NULL,
            score INTEGER NOT NULL,
            PRIMARY KEY (match_id, player_index)
          )
        ''');
        await db.execute('''
          CREATE TABLE match_answers (
            match_id TEXT NOT NULL,
            question_index INTEGER NOT NULL,
            player_index INTEGER NOT NULL,
            question TEXT NOT NULL,
            selected_answer TEXT,
            correct_answer TEXT NOT NULL,
            outcome TEXT NOT NULL,
            seconds INTEGER NOT NULL,
            PRIMARY KEY (match_id, question_index),
            FOREIGN KEY (match_id, player_index)
              REFERENCES match_players(match_id, player_index) ON DELETE CASCADE
          )
        ''');
        await db.execute(
          'CREATE INDEX matches_played_at ON matches (played_at DESC)',
        );
        await db.execute(
          'CREATE INDEX match_answers_player '
          'ON match_answers (match_id, player_index)',
        );
      },
    );
  }

  Future<void> save(MatchResult match) async {
    final db = await _database();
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
      await batch.commit(noResult: true);
    });
  }

  Future<List<MatchSummary>> loadHistory() async {
    final db = await _database();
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
    final db = await _database();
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
