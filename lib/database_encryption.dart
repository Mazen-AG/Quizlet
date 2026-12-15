import 'dart:io';

import 'package:flutter/services.dart';
import 'package:sqflite_sqlcipher/sqflite.dart';

class DatabaseEncryption {
  static const _keyChannel = MethodChannel('quizlet/database_key');

  static Future<String> prepare(String filename) async {
    final file = File(filename);
    final hasData = await file.exists() && await file.length() > 0;
    final isPlaintext = hasData && await _hasSqliteHeader(file);
    final password = await _keyChannel.invokeMethod<String>(
      'databasePassword',
      {'allowCreate': !hasData || isPlaintext},
    );
    if (password == null || password.isEmpty) {
      throw StateError('The protected database key is unavailable.');
    }

    if (isPlaintext) {
      try {
        await _migrate(file, password);
      } catch (_) {
        throw StateError(
          'Could not encrypt the database. Existing data was kept.',
        );
      }
    } else if (hasData) {
      // Check the key in read-only mode before opening the app's writable DB.
      try {
        await _checkKey(filename, password);
      } catch (_) {
        throw StateError('Could not unlock the protected database.');
      }
    }
    return password;
  }

  static Future<bool> _hasSqliteHeader(File file) async {
    final reader = await file.open();
    try {
      return String.fromCharCodes(await reader.read(16)) ==
          'SQLite format 3\x00';
    } finally {
      await reader.close();
    }
  }

  static Future<void> _checkKey(String filename, String password) async {
    final db = await openDatabase(
      filename,
      password: password,
      readOnly: true,
      singleInstance: false,
    );
    try {
      await db.rawQuery('SELECT count(*) FROM sqlite_master');
    } finally {
      await db.close();
    }
  }

  static Future<void> _migrate(File original, String password) async {
    final temporary = File('${original.path}.cipher-new');
    await deleteDatabase(temporary.path);
    try {
      final encrypted = await openDatabase(
        temporary.path,
        password: password,
        singleInstance: false,
      );
      try {
        await encrypted.execute('PRAGMA temp_store = MEMORY');
        await encrypted.execute("ATTACH DATABASE ? AS legacy KEY ''", [
          original.path,
        ]);
        final mode = await encrypted.rawQuery(
          'PRAGMA legacy.journal_mode=DELETE',
        );
        if (mode.single.values.single != 'delete') {
          throw StateError(
            'Could not finish pending writes in the old database.',
          );
        }

        final version = Sqflite.firstIntValue(
          await encrypted.rawQuery('PRAGMA legacy.user_version'),
        )!;
        final originalCounts = await _rowCounts(encrypted, 'legacy');
        await encrypted.rawQuery("SELECT sqlcipher_export('main', 'legacy')");
        await encrypted.execute('PRAGMA user_version = $version');
        await encrypted.execute('DETACH DATABASE legacy');

        final newCounts = await _rowCounts(encrypted, 'main');
        final integrity = await encrypted.rawQuery('PRAGMA integrity_check');
        if (newCounts.length != originalCounts.length ||
            originalCounts.entries.any(
              (row) => newCounts[row.key] != row.value,
            ) ||
            integrity.length != 1 ||
            integrity.single.values.single != 'ok') {
          throw StateError('The encrypted copy could not be verified.');
        }
      } finally {
        await encrypted.close();
      }

      if (await _hasSqliteHeader(temporary)) {
        throw StateError('The new database is still readable without a key.');
      }
      await _checkKey(temporary.path, password);

      // The old database was checkpointed in DELETE journal mode above.
      for (final suffix in ['-journal', '-wal', '-shm']) {
        final sidecar = File('${original.path}$suffix');
        if (await sidecar.exists()) await sidecar.delete();
      }
      // On Android, renaming within the same directory replaces the old file.
      await temporary.rename(original.path);
    } finally {
      await deleteDatabase(temporary.path);
    }
  }

  static Future<Map<String, int>> _rowCounts(Database db, String schema) async {
    final tables = await db.rawQuery(
      "SELECT name FROM $schema.sqlite_master WHERE type = 'table' "
      "AND substr(name, 1, 7) <> 'sqlite_'",
    );
    final counts = <String, int>{};
    for (final table in tables) {
      final name = table['name'] as String;
      final quoted = name.replaceAll('"', '""');
      counts[name] = Sqflite.firstIntValue(
        await db.rawQuery('SELECT count(*) FROM $schema."$quoted"'),
      )!;
    }
    return counts;
  }
}
