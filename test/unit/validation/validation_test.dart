import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/views/screens/login_screen.dart';
import 'package:quizlet/view_models/profile_view_model.dart';
import 'package:quizlet/data/local/question_pack_store.dart';
import 'package:quizlet/models/trivia_question.dart';

void main() {
  group('Nickname validation (3–15 characters)', () {
    test('accepts names of 3 and 15 characters', () {
      expect(ProfileViewModel.validateNickname('Ann'), isNull);
      expect(ProfileViewModel.validateNickname('A' * 15), isNull);
    });

    test('rejects names that are too short or too long', () {
      expect(ProfileViewModel.validateNickname('Al'), isNotNull);
      expect(ProfileViewModel.validateNickname('A' * 16), isNotNull);
      expect(ProfileViewModel.validateNickname(''), isNotNull);
      expect(ProfileViewModel.validateNickname(null), isNotNull);
    });

    test('ignores spaces around the name', () {
      expect(ProfileViewModel.validateNickname('  Al  '), isNotNull);
      expect(ProfileViewModel.validateNickname('  Ali  '), isNull);
    });

    test('counts characters, not bytes', () {
      expect(ProfileViewModel.validateNickname('مازن'), isNull);
      expect(ProfileViewModel.validateNickname('😀😀😀'), isNull);
    });

    test('rejects slashes and control characters', () {
      expect(ProfileViewModel.validateNickname('ab/cd'), isNotNull);
      expect(ProfileViewModel.validateNickname('ab\ncd'), isNotNull);
    });
  });

  group('Email validation', () {
    test('accepts a normal address', () {
      expect(validateEmail('player@example.com'), isNull);
      expect(validateEmail('  player@example.com  '), isNull);
    });

    test('rejects empty and malformed addresses', () {
      expect(validateEmail(null), isNotNull);
      expect(validateEmail(''), isNotNull);
      expect(validateEmail('player'), isNotNull);
      expect(validateEmail('player@example'), isNotNull);
      expect(validateEmail('pla yer@example.com'), isNotNull);
    });
  });

  group('Question pack validation (5–50 questions, title)', () {
    TriviaQuestion question(int i) => TriviaQuestion(
      text: 'Question $i',
      answers: ['A$i', 'B$i', 'C$i', 'D$i'],
      correctAnswer: 'A$i',
    );

    // These checks run before the database is opened.
    test('rejects an empty title', () {
      expect(
        () => QuestionPackStore().save(
          ownerUid: 'u1',
          title: '   ',
          questions: [for (var i = 0; i < 5; i++) question(i)],
        ),
        throwsArgumentError,
      );
    });

    test('rejects fewer than 5 questions', () {
      expect(
        () => QuestionPackStore().save(
          ownerUid: 'u1',
          title: 'Pack',
          questions: [for (var i = 0; i < 4; i++) question(i)],
        ),
        throwsArgumentError,
      );
    });

    test('rejects more than 50 questions', () {
      expect(
        () => QuestionPackStore().save(
          ownerUid: 'u1',
          title: 'Pack',
          questions: [for (var i = 0; i < 51; i++) question(i)],
        ),
        throwsArgumentError,
      );
    });
  });
}
