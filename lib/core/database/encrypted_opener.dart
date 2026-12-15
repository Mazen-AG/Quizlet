import 'dart:convert';
import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart' as cipher;

import 'app_database.dart';

/// Keeps the database key in secure storage (Android Keystore, iOS Keychain).
/// The key is created randomly on first launch and never leaves the device.
class DatabaseKeyStore {
  DatabaseKeyStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  static const _keyName = 'quiz_arena_db_key';

  Future<String> readOrCreateKey() async {
    final existing = await _storage.read(key: _keyName);
    if (existing != null) return existing;
    final random = Random.secure();
    final bytes = List<int>.generate(32, (_) => random.nextInt(256));
    final key = base64UrlEncode(bytes);
    await _storage.write(key: _keyName, value: key);
    return key;
  }
}

/// Opens `quiz_arena.db` with SQLCipher, using the key from [keyStore].
DatabaseOpener encryptedOpener(DatabaseKeyStore keyStore) {
  return ({
    required int version,
    required onCreate,
    required onConfigure,
    required onUpgrade,
  }) async {
    final path = p.join(await cipher.getDatabasesPath(), 'quiz_arena.db');
    return cipher.openDatabase(
      path,
      password: await keyStore.readOrCreateKey(),
      version: version,
      onConfigure: onConfigure,
      onCreate: onCreate,
      onUpgrade: onUpgrade,
    );
  };
}
