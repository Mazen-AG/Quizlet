import 'dart:convert';

import 'package:sqflite_common/sqlite_api.dart';

import '../../../core/database/app_database.dart';
import '../../models/models.dart';

/// Custom question packs (`question_packs` + `pack_questions`).
class PackDao {
  PackDao(this._db);

  final AppDatabase _db;

  /// Saves a pack and replaces its questions in one transaction.
  Future<void> save(QuestionPack pack) {
    return _db.use((db) {
      return db.transaction((txn) async {
        await txn.insert('question_packs', {
          'id': pack.id,
          'owner_id': pack.ownerId,
          'owner_nickname': pack.ownerNickname,
          'title': pack.title,
          'description': pack.description,
          'share_code': pack.shareCode,
          'updated_at': pack.updatedAt.millisecondsSinceEpoch,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
        // Clear the old questions, then write the edited list in order.
        await txn.delete(
          'pack_questions',
          where: 'pack_id = ?',
          whereArgs: [pack.id],
        );
        final batch = txn.batch();
        for (var index = 0; index < pack.questions.length; index++) {
          final question = pack.questions[index];
          batch.insert('pack_questions', {
            'id': question.id,
            'pack_id': pack.id,
            'position': index,
            'question': question.text,
            'correct_answer': question.correctAnswer,
            'incorrect_answers': jsonEncode(question.incorrectAnswers),
          });
        }
        await batch.commit(noResult: true);
      });
    });
  }

  Future<List<QuestionPack>> all() {
    return _db.use((db) async {
      final packs = await db.query(
        'question_packs',
        orderBy: 'updated_at DESC',
      );
      final questions = await db.query(
        'pack_questions',
        orderBy: 'pack_id, position',
      );
      final byPack = <String, List<TriviaQuestion>>{};
      for (final row in questions) {
        byPack
            .putIfAbsent(row['pack_id'] as String, () => [])
            .add(TriviaQuestion.fromDb(row));
      }
      return [
        for (final row in packs)
          QuestionPack(
            id: row['id'] as String,
            ownerId: row['owner_id'] as String,
            ownerNickname: row['owner_nickname'] as String,
            title: row['title'] as String,
            description: row['description'] as String,
            shareCode: row['share_code'] as String?,
            updatedAt: DateTime.fromMillisecondsSinceEpoch(
              row['updated_at'] as int,
            ),
            questions: byPack[row['id']] ?? const [],
          ),
      ];
    });
  }

  Future<QuestionPack?> byId(String id) async {
    final packs = await all();
    for (final pack in packs) {
      if (pack.id == id) return pack;
    }
    return null;
  }

  Future<void> delete(String id) {
    return _db.use((db) async {
      await db.delete('question_packs', where: 'id = ?', whereArgs: [id]);
    });
  }
}
