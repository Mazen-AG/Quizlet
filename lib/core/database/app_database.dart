import 'dart:async';

import 'package:sqflite_common/sqlite_api.dart';

/// Opens the database. In the app this is SQLCipher (encrypted); in tests it
/// is an in-memory FFI database.
typedef DatabaseOpener =
    Future<Database> Function({
      required int version,
      required OnDatabaseCreateFn onCreate,
      required OnDatabaseConfigureFn onConfigure,
      required OnDatabaseVersionChangeFn onUpgrade,
    });

/// The app's SQLite database.
///
/// Encryption: the file is encrypted with SQLCipher using a random key kept
/// in the Android Keystore / iOS Keychain (see `encrypted_opener.dart`).
/// When the app goes to the background [lock] closes the database, so the
/// key is no longer held in memory and the file on disk stays encrypted
/// while the app is inactive. The next query reopens it.
class AppDatabase {
  AppDatabase(this._opener);

  static const schemaVersion = 1;

  final DatabaseOpener _opener;
  Database? _db;
  Future<Database>? _opening;
  int _activeUsers = 0;
  bool _lockRequested = false;

  bool get isOpen => _db != null;

  /// Returns the open database, opening (and decrypting) it if needed.
  Future<Database> get database async {
    final db = _db;
    if (db != null) return db;
    return _opening ??= _open().whenComplete(() => _opening = null);
  }

  Future<Database> _open() async {
    final db = await _opener(
      version: schemaVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) => createSchema(db),
      onUpgrade: (db, oldVersion, newVersion) async {
        // Version 1 is the first schema. Future migrations go here.
      },
    );
    _db = db;
    _lockRequested = false;
    return db;
  }

  /// Runs [action] with the open database and keeps it open until [action]
  /// finishes, even if the app is paused at the same moment.
  Future<T> use<T>(Future<T> Function(Database db) action) async {
    _activeUsers++;
    try {
      return await action(await database);
    } finally {
      _activeUsers--;
      if (_lockRequested && _activeUsers == 0) await _close();
    }
  }

  /// Closes the database when the app becomes inactive.
  Future<void> lock() async {
    _lockRequested = true;
    if (_activeUsers == 0) await _close();
  }

  Future<void> _close() async {
    final db = _db;
    _db = null;
    _lockRequested = false;
    await db?.close();
  }

  /// Creates every table and index. Foreign keys keep the data consistent and
  /// the indexes match the queries the main screens run.
  static Future<void> createSchema(DatabaseExecutor db) async {
    final batch = db.batch();

    batch.execute('''
      CREATE TABLE players (
        id TEXT PRIMARY KEY,
        nickname TEXT NOT NULL,
        email TEXT,
        is_guest INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL
      )''');

    batch.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY,
        name TEXT NOT NULL,
        fetched_at INTEGER NOT NULL
      )''');

    // Questions cached from the API for offline play. `used` makes sure a
    // question is not repeated until the whole pool has been played.
    batch.execute('''
      CREATE TABLE cached_questions (
        id TEXT PRIMARY KEY,
        -- Matches categories.id. Not a foreign key, because a question can
        -- arrive before the category list has been cached.
        category_id INTEGER NOT NULL,
        category_name TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        question TEXT NOT NULL,
        correct_answer TEXT NOT NULL,
        incorrect_answers TEXT NOT NULL,
        used INTEGER NOT NULL DEFAULT 0,
        fetched_at INTEGER NOT NULL
      )''');
    batch.execute(
      'CREATE INDEX idx_cached_pool ON cached_questions(category_id, difficulty, used)',
    );

    batch.execute('''
      CREATE TABLE question_packs (
        id TEXT PRIMARY KEY,
        -- Imported packs belong to other players, so this is not a key into
        -- the local players table.
        owner_id TEXT NOT NULL,
        owner_nickname TEXT NOT NULL DEFAULT '',
        title TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        share_code TEXT UNIQUE,
        updated_at INTEGER NOT NULL
      )''');
    batch.execute(
      'CREATE INDEX idx_packs_owner ON question_packs(owner_id, updated_at DESC)',
    );

    batch.execute('''
      CREATE TABLE pack_questions (
        id TEXT NOT NULL,
        pack_id TEXT NOT NULL REFERENCES question_packs(id) ON DELETE CASCADE,
        position INTEGER NOT NULL,
        question TEXT NOT NULL,
        correct_answer TEXT NOT NULL,
        incorrect_answers TEXT NOT NULL,
        PRIMARY KEY (pack_id, position)
      )''');

    batch.execute('''
      CREATE TABLE matches (
        id TEXT PRIMARY KEY,
        player_id TEXT NOT NULL REFERENCES players(id) ON DELETE CASCADE,
        mode TEXT NOT NULL,
        category_id INTEGER NOT NULL,
        category_name TEXT NOT NULL,
        difficulty TEXT NOT NULL,
        total_score INTEGER NOT NULL,
        correct_count INTEGER NOT NULL,
        question_count INTEGER NOT NULL,
        duration_ms INTEGER NOT NULL,
        finished_at INTEGER NOT NULL,
        player_scores TEXT NOT NULL DEFAULT '{}',
        challenge_id TEXT,
        pack_id TEXT
      )''');
    batch.execute(
      'CREATE INDEX idx_matches_player ON matches(player_id, finished_at DESC)',
    );

    batch.execute('''
      CREATE TABLE match_answers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        match_id TEXT NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
        position INTEGER NOT NULL,
        player_name TEXT NOT NULL,
        question TEXT NOT NULL,
        correct_answer TEXT NOT NULL,
        chosen_answer TEXT,
        is_correct INTEGER NOT NULL,
        time_taken_ms INTEGER NOT NULL,
        points INTEGER NOT NULL
      )''');
    batch.execute(
      'CREATE INDEX idx_answers_match ON match_answers(match_id, position)',
    );

    // The app's own offline queue. The primary key is the match id (or
    // challenge/pack id), so one change can never be queued twice.
    batch.execute('''
      CREATE TABLE pending_scores (
        id TEXT PRIMARY KEY,
        kind TEXT NOT NULL,
        payload TEXT NOT NULL,
        created_at INTEGER NOT NULL,
        attempts INTEGER NOT NULL DEFAULT 0,
        last_error TEXT
      )''');
    batch.execute(
      'CREATE INDEX idx_pending_created ON pending_scores(created_at)',
    );

    await batch.commit(noResult: true);
  }
}
