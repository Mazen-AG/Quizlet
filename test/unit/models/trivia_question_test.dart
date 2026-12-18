import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/models/trivia_question.dart';

void main() {
  group('TriviaQuestion.fromJson (API response decoding)', () {
    Map<String, dynamic> encoded() => {
      'type': 'multiple',
      'difficulty': 'medium',
      'category': 'Science%3A%20Computers',
      'question': 'What%20does%20%22CPU%22%20stand%20for%3F',
      'correct_answer': 'Central%20Processing%20Unit',
      'incorrect_answers': [
        'Central%20Process%20Unit',
        'Computer%20Personal%20Unit',
        'Central%20Processor%20Unit',
      ],
    };

    test('decodes url3986-encoded question, answers and category', () {
      final question = TriviaQuestion.fromJson(encoded());

      expect(question.text, 'What does "CPU" stand for?');
      expect(question.correctAnswer, 'Central Processing Unit');
      expect(question.category, 'Science: Computers');
      expect(question.difficulty, 'medium');
    });

    test('keeps the correct answer and all three wrong answers', () {
      final question = TriviaQuestion.fromJson(encoded());

      expect(question.answers, hasLength(4));
      expect(
        question.answers,
        unorderedEquals([
          'Central Processing Unit',
          'Central Process Unit',
          'Computer Personal Unit',
          'Central Processor Unit',
        ]),
      );
      expect(question.answers, contains(question.correctAnswer));
    });

    test('answers cannot be changed after decoding', () {
      final question = TriviaQuestion.fromJson(encoded());

      expect(() => question.answers.add('x'), throwsUnsupportedError);
    });

    test('decodes special characters such as & and accents', () {
      final json = encoded()
        ..['question'] = Uri.encodeComponent('Tom & Jerry — café?')
        ..['correct_answer'] = Uri.encodeComponent('Ça va');
      final question = TriviaQuestion.fromJson(json);

      expect(question.text, 'Tom & Jerry — café?');
      expect(question.correctAnswer, 'Ça va');
    });

    test('fails on a malformed response', () {
      expect(
        () => TriviaQuestion.fromJson({'question': 'x'}),
        throwsA(isA<TypeError>()),
      );
    });
  });

  group('TriviaQuestion shared JSON (custom packs and challenges)', () {
    const question = TriviaQuestion(
      text: 'Capital of Egypt?',
      answers: ['Aswan', 'Cairo', 'Luxor', 'Giza'],
      correctAnswer: 'Cairo',
    );

    test('round-trips through toSharedJson and fromSharedJson', () {
      final json = question.toSharedJson();
      expect(json['correctIndex'], 1);

      final copy = TriviaQuestion.fromSharedJson(json);
      expect(copy.text, question.text);
      expect(copy.answers, question.answers);
      expect(copy.correctAnswer, 'Cairo');
    });

    Map<String, Object?> valid() => {
      'text': 'Q?',
      'answers': ['A', 'B', 'C', 'D'],
      'correctIndex': 0,
    };

    test('accepts a valid question', () {
      expect(TriviaQuestion.fromSharedJson(valid()).correctAnswer, 'A');
    });

    final invalid = <String, Map<String, Object?> Function()>{
      'empty question text': () => valid()..['text'] = '   ',
      'only three options': () => valid()..['answers'] = ['A', 'B', 'C'],
      'five options': () => valid()..['answers'] = ['A', 'B', 'C', 'D', 'E'],
      'an empty option': () => valid()..['answers'] = ['A', ' ', 'C', 'D'],
      'two equal options': () => valid()..['answers'] = ['A', 'B', 'b', 'D'],
      'no correct answer': () => valid()..remove('correctIndex'),
      'correct index out of range': () => valid()..['correctIndex'] = 4,
      'negative correct index': () => valid()..['correctIndex'] = -1,
      'a non-string option': () => valid()..['answers'] = ['A', 'B', 3, 'D'],
    };

    invalid.forEach((name, build) {
      test('rejects $name', () {
        expect(
          () => TriviaQuestion.fromSharedJson(build()),
          throwsFormatException,
        );
      });
    });

    test('rejects something that is not a map', () {
      expect(
        () => TriviaQuestion.fromSharedJson('text'),
        throwsFormatException,
      );
    });
  });
}
