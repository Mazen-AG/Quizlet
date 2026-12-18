import 'dart:convert';

import 'package:sqflite_sqlcipher/sqflite.dart';

import '../../models/game_settings.dart';
import 'quiz_database.dart';
import '../../models/trivia_question.dart';

class TriviaCache {
  Future<void> saveCategories(Map<int, String> categories) async {
    final db = await QuizDatabase.open();
    final batch = db.batch();
    for (final entry in categories.entries) {
      batch.insert('categories', {
        'name': entry.value,
        'api_id': entry.key,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<Map<int, String>> loadCategories() async {
    final db = await QuizDatabase.open();
    final rows = await db.query(
      'categories',
      where: 'api_id IS NOT NULL',
      orderBy: 'api_id',
    );
    return {
      for (final row in rows) row['api_id'] as int: row['name'] as String,
    };
  }

  Future<void> saveQuestions(List<TriviaQuestion> questions) async {
    final db = await QuizDatabase.open();
    final batch = db.batch();
    // A mixed round can load before the category list arrives.
    for (final category in questions.map((q) => q.category).toSet()) {
      batch.insert('categories', {
        'name': category,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    for (final question in questions) {
      batch.insert('cached_questions', {
        'question': question.text,
        'category': question.category,
        'difficulty': question.difficulty,
        'answers': jsonEncode(question.answers),
        'correct_answer': question.correctAnswer,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
    await batch.commit(noResult: true);
  }

  Future<List<TriviaQuestion>> loadQuestions(GameSettings settings) async {
    final db = await QuizDatabase.open();
    final filters = <String>[];
    final args = <Object>[];
    if (settings.category != 'Any category') {
      filters.add('q.category = ?');
      args.add(settings.category);
    }
    if (settings.difficulty != 'Any difficulty') {
      filters.add('q.difficulty = ?');
      args.add(settings.difficulty.toLowerCase());
      // Changing difficulty must not skip unseen questions in this category.
      filters.add('''
        (q.used = 0 OR NOT EXISTS (
          SELECT 1 FROM cached_questions AS other
          WHERE other.category = q.category AND other.used = 0
            AND other.difficulty <> q.difficulty
        ))
      ''');
    }
    final rows = await db.query(
      'cached_questions AS q',
      where: filters.isEmpty ? null : filters.join(' AND '),
      whereArgs: args,
      orderBy: 'q.used, RANDOM()',
      limit: settings.questionCount,
    );
    return [
      for (final row in rows)
        TriviaQuestion(
          text: row['question'] as String,
          category: row['category'] as String,
          difficulty: row['difficulty'] as String,
          answers: (jsonDecode(row['answers'] as String) as List)
              .cast<String>(),
          correctAnswer: row['correct_answer'] as String,
        ),
    ];
  }

  Future<void> markShown(TriviaQuestion question) async {
    final db = await QuizDatabase.open();
    await db.transaction((txn) async {
      // Only start a new cycle once the whole category has been shown.
      await txn.rawUpdate(
        '''
        UPDATE cached_questions SET used = 0
        WHERE category = ? AND NOT EXISTS (
          SELECT 1 FROM cached_questions WHERE category = ? AND used = 0
        )
      ''',
        [question.category, question.category],
      );
      await txn.update(
        'cached_questions',
        {'used': 1},
        where: 'question = ?',
        whereArgs: [question.text],
      );
    });
  }
}
