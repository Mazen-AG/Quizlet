import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

class QuizDatabase {
  static Future<Database>? _opening;

  static Future<Database> open() async {
    final opening = _opening ??= _open();
    try {
      return await opening;
    } catch (_) {
      if (identical(_opening, opening)) _opening = null;
      rethrow;
    }
  }

  static Future<Database> _open() async {
    return openDatabase(
      path.join(await getDatabasesPath(), 'quizlet.db'),
      version: 3,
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
        await _createQuestionCache(db);
        await _createPendingScores(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _createQuestionCache(db);
        if (oldVersion < 3) await _createPendingScores(db);
      },
    );
  }

  static Future<void> _createQuestionCache(Database db) async {
    await db.execute('''
      CREATE TABLE categories (
        name TEXT PRIMARY KEY NOT NULL,
        api_id INTEGER UNIQUE
      )
    ''');
    await db.execute('''
      CREATE TABLE cached_questions (
        question TEXT PRIMARY KEY NOT NULL,
        category TEXT NOT NULL REFERENCES categories(name),
        difficulty TEXT NOT NULL,
        answers TEXT NOT NULL,
        correct_answer TEXT NOT NULL,
        used INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX questions_by_category '
      'ON cached_questions (category, used, difficulty)',
    );
  }

  static Future<void> _createPendingScores(Database db) async {
    await db.execute('''
      CREATE TABLE pending_scores (
        match_id TEXT PRIMARY KEY NOT NULL,
        player_index INTEGER NOT NULL,
        FOREIGN KEY (match_id, player_index)
          REFERENCES match_players(match_id, player_index) ON DELETE CASCADE
      )
    ''');
  }
}
