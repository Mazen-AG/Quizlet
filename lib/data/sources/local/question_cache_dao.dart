import 'dart:convert';
import 'dart:math';

import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/app_database.dart';
import '../../models/models.dart';

/// Categories and questions cached from the API (`categories`,
/// `cached_questions`), so they can be used offline.
class QuestionCacheDao {
  QuestionCacheDao(this._db, {Random? random, DateTime Function()? clock})
    : _random = random,
      _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final Random? _random;
  final DateTime Function() _clock;

  Future<void> saveCategories(List<Category> categories) {
    return _db.use((db) async {
      final now = _clock().millisecondsSinceEpoch;
      final batch = db.batch();
      for (final category in categories) {
        batch.insert('categories', {
          'id': category.id,
          'name': category.name,
          'fetched_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<Category>> categories() {
    return _db.use((db) async {
      final rows = await db.query('categories', orderBy: 'name');
      return rows.map(Category.fromDb).toList();
    });
  }

  /// Stores questions fetched online. They are saved as already used, since
  /// the player is about to see them.
  Future<void> saveQuestions(
    List<TriviaQuestion> questions, {
    required int requestedCategoryId,
  }) {
    return _db.use((db) async {
      final idsByName = {
        for (final row in await db.query('categories'))
          row['name'] as String: row['id'] as int,
      };
      final now = _clock().millisecondsSinceEpoch;
      final batch = db.batch();
      for (final question in questions) {
        batch.insert('cached_questions', {
          'id': question.id,
          'category_id': idsByName[question.category] ?? requestedCategoryId,
          'category_name': question.category,
          'difficulty': question.difficulty,
          'question': question.text,
          'correct_answer': question.correctAnswer,
          'incorrect_answers': jsonEncode(question.incorrectAnswers),
          'used': 1,
          'fetched_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    });
  }

  /// Picks [count] cached questions for offline play.
  ///
  /// Rule from the spec: a cached question is not repeated until every
  /// cached question of that pool (category, and difficulty if one was
  /// chosen) has been used. Unused questions are taken first; only when the
  /// pool runs out are the used flags reset and the rest drawn.
  Future<List<TriviaQuestion>> takeForOfflinePlay({
    required int categoryId,
    String? difficulty,
    required int count,
  }) {
    return _db.use((db) {
      return db.transaction((txn) async {
        final where = <String>[];
        final args = <Object>[];
        if (categoryId != 0) {
          where.add('category_id = ?');
          args.add(categoryId);
        }
        if (difficulty != null) {
          where.add('difficulty = ?');
          args.add(difficulty);
        }
        final pool = where.isEmpty ? '1 = 1' : where.join(' AND ');

        final unused = await txn.query(
          'cached_questions',
          where: '$pool AND used = 0',
          whereArgs: args,
          orderBy: 'RANDOM()',
          limit: count,
        );
        final picked = [...unused];

        if (picked.length < count) {
          // Every question of the pool has been seen: start a new cycle.
          await txn.update(
            'cached_questions',
            {'used': 0},
            where: pool,
            whereArgs: args,
          );
          final pickedIds = picked.map((row) => row['id']).toList();
          final more = await txn.query(
            'cached_questions',
            where: pickedIds.isEmpty
                ? pool
                : '$pool AND id NOT IN (${List.filled(pickedIds.length, '?').join(',')})',
            whereArgs: [...args, ...pickedIds],
            orderBy: 'RANDOM()',
            limit: count - picked.length,
          );
          picked.addAll(more);
        }

        final ids = picked.map((row) => row['id'] as String).toList();
        if (ids.isNotEmpty) {
          await txn.update(
            'cached_questions',
            {'used': 1},
            where: 'id IN (${List.filled(ids.length, '?').join(',')})',
            whereArgs: ids,
          );
        }
        return [
          for (final row in picked) TriviaQuestion.fromDb(row, random: _random),
        ];
      });
    });
  }

  /// How many questions are cached for a category (0 = all).
  Future<int> cachedCount({int categoryId = 0}) {
    return _db.use((db) async {
      final rows = await db.rawQuery(
        categoryId == 0
            ? 'SELECT COUNT(*) AS n FROM cached_questions'
            : 'SELECT COUNT(*) AS n FROM cached_questions WHERE category_id = ?',
        categoryId == 0 ? null : [categoryId],
      );
      return (rows.first['n'] as int?) ?? 0;
    });
  }
}
