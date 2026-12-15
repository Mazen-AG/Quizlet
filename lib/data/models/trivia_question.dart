import 'dart:convert';
import 'dart:math';

/// One multiple-choice question.
///
/// Questions are requested from Open Trivia DB with `encode=url3986`, so
/// every text field arrives percent-encoded. [TriviaQuestion.fromApiJson]
/// decodes them here, in the model layer.
class TriviaQuestion {
  const TriviaQuestion({
    required this.id,
    required this.text,
    required this.correctAnswer,
    required this.incorrectAnswers,
    required this.answers,
    this.category = '',
    this.difficulty = '',
  });

  /// Builds a question and shuffles its four options.
  factory TriviaQuestion.create({
    String? id,
    required String text,
    required String correctAnswer,
    required List<String> incorrectAnswers,
    String category = '',
    String difficulty = '',
    Random? random,
  }) {
    final answers = [correctAnswer, ...incorrectAnswers]..shuffle(random);
    return TriviaQuestion(
      id: id ?? idFor(text),
      text: text,
      correctAnswer: correctAnswer,
      incorrectAnswers: List.unmodifiable(incorrectAnswers),
      answers: List.unmodifiable(answers),
      category: category,
      difficulty: difficulty,
    );
  }

  /// Parses one item of the `results` array returned by `/api.php`.
  factory TriviaQuestion.fromApiJson(
    Map<String, dynamic> json, {
    Random? random,
  }) {
    String decode(Object? value) => Uri.decodeComponent(value as String);
    return TriviaQuestion.create(
      text: decode(json['question']),
      correctAnswer: decode(json['correct_answer']),
      incorrectAnswers: [
        for (final answer in json['incorrect_answers'] as List) decode(answer),
      ],
      category: json['category'] == null ? '' : decode(json['category']),
      difficulty: json['difficulty'] == null ? '' : decode(json['difficulty']),
      random: random,
    );
  }

  /// Reads a row of the `cached_questions` or `pack_questions` table.
  factory TriviaQuestion.fromDb(Map<String, Object?> row, {Random? random}) {
    return TriviaQuestion.create(
      id: row['id'] as String,
      text: row['question'] as String,
      correctAnswer: row['correct_answer'] as String,
      incorrectAnswers: (jsonDecode(row['incorrect_answers'] as String) as List)
          .cast<String>(),
      category: (row['category_name'] as String?) ?? '',
      difficulty: (row['difficulty'] as String?) ?? '',
      random: random,
    );
  }

  /// Reads a question stored in Firestore (challenges and shared packs).
  factory TriviaQuestion.fromMap(Map<String, dynamic> map, {Random? random}) {
    return TriviaQuestion.create(
      id: map['id'] as String?,
      text: map['question'] as String,
      correctAnswer: map['correct_answer'] as String,
      incorrectAnswers: (map['incorrect_answers'] as List).cast<String>(),
      category: (map['category'] as String?) ?? '',
      difficulty: (map['difficulty'] as String?) ?? '',
      random: random,
    );
  }

  /// A stable id from the question text, so the same question fetched twice
  /// is stored only once in the cache.
  static String idFor(String text) {
    // FNV-1a 64-bit hash written as hex: short, stable and dependency-free.
    var hash = 0xcbf29ce484222325;
    for (final unit in utf8.encode(text)) {
      hash ^= unit;
      // Dart ints are 64-bit on mobile, so the product wraps like in C.
      hash = hash * 0x100000001b3;
    }
    return hash.toUnsigned(64).toRadixString(16).padLeft(16, '0');
  }

  final String id;
  final String text;
  final String correctAnswer;
  final List<String> incorrectAnswers;

  /// The four options in display order.
  final List<String> answers;
  final String category;
  final String difficulty;

  Map<String, dynamic> toMap() => {
    'id': id,
    'question': text,
    'correct_answer': correctAnswer,
    'incorrect_answers': incorrectAnswers,
    'category': category,
    'difficulty': difficulty,
  };
}
