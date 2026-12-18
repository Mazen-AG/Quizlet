import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/data/local/question_pack_store.dart';
import 'package:quizlet/data/firebase/shared_question_pack_store.dart';
import 'package:quizlet/models/trivia_question.dart';

QuestionPack pack() => QuestionPack(
  id: 1,
  title: 'Capitals',
  questions: [
    for (var i = 0; i < 5; i++)
      TriviaQuestion(
        text: 'Capital $i?',
        answers: ['City $i', 'Town $i', 'Village $i', 'Port $i'],
        correctAnswer: 'City $i',
      ),
  ],
);

void main() {
  late FakeFirebaseFirestore db;
  late SharedQuestionPackStore store;

  setUp(() {
    db = FakeFirebaseFirestore();
    store = SharedQuestionPackStore(db);
  });

  test('a published pack can be fetched with its code', () async {
    final code = await store.publish(pack(), ownerUid: 'me');

    expect(SharedQuestionPackStore.isShareCode(code), isTrue);
    final fetched = await store.fetch(code);
    expect(fetched.title, 'Capitals');
    expect(fetched.questions, hasLength(5));
    expect(fetched.questions.first.text, 'Capital 0?');
    expect(fetched.questions.first.correctAnswer, 'City 0');
  });

  test('saves the owner with the shared pack', () async {
    final code = await store.publish(pack(), ownerUid: 'me');

    final doc = await db.doc('shared_question_packs/$code').get();
    expect(doc.data()?['ownerUid'], 'me');
  });

  test('rejects a code with the wrong format', () async {
    await expectLater(store.fetch('short'), throwsA(isA<FormatException>()));
  });

  test('explains when no pack has the code', () async {
    await expectLater(
      store.fetch('abcdefghij0123456789'),
      throwsA(
        isA<FormatException>().having(
          (error) => error.message,
          'message',
          contains('No question pack'),
        ),
      ),
    );
  });

  test('rejects a shared pack with an invalid question', () async {
    await db.doc('shared_question_packs/abcdefghij0123456789').set({
      'title': 'Broken',
      'questions': [
        {
          'text': 'Same answers?',
          'answers': ['A', 'A', 'B', 'C'],
          'correctIndex': 0,
        },
      ],
    });

    await expectLater(
      store.fetch('abcdefghij0123456789'),
      throwsA(isA<FormatException>()),
    );
  });
}
