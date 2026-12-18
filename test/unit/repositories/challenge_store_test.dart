import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quizlet/data/firebase/challenge_store.dart';
import 'package:quizlet/models/game_settings.dart';
import 'package:quizlet/models/trivia_question.dart';

const me = 'meeeeeeeeeeeeeeeeeeeeeeeeee1';
const friend = 'friendddddddddddddddddddddd2';

List<TriviaQuestion> questions(int count) => [
  for (var i = 0; i < count; i++)
    TriviaQuestion(
      text: 'Question $i?',
      answers: ['Right $i', 'Wrong $i a', 'Wrong $i b', 'Wrong $i c'],
      correctAnswer: 'Right $i',
    ),
];

GameSettings settings(int count) => GameSettings(
  category: 'Science',
  difficulty: 'Easy',
  questionCount: count,
  playerNames: const [],
);

void main() {
  late FakeFirebaseFirestore db;
  late ChallengeStore store;

  setUp(() {
    db = FakeFirebaseFirestore();
    store = ChallengeStore(db);
  });

  Future<void> addChallenge(
    String id, {
    String sender = me,
    String recipient = friend,
    int questionCount = 5,
    DateTime? createdAt,
  }) => db.doc('challenges/$id').set({
    'senderUid': sender,
    'recipientUid': recipient,
    'category': 'Science',
    'difficulty': 'Easy',
    'questions': [
      for (final question in questions(questionCount)) question.toSharedJson(),
    ],
    'createdAt': Timestamp.fromDate(createdAt ?? DateTime(2026, 12, 16)),
  });

  group('isFriendCode', () {
    test('accepts a Firebase user id', () {
      expect(ChallengeStore.isFriendCode(friend), isTrue);
    });

    test('rejects short codes and symbols', () {
      expect(ChallengeStore.isFriendCode('abc'), isFalse);
      expect(ChallengeStore.isFriendCode('$friend/x'), isFalse);
      expect(ChallengeStore.isFriendCode(''), isFalse);
    });
  });

  group('send', () {
    test('saves the exact question set for the friend', () async {
      await store.enableFriendCode(friend);

      await store.send(
        senderUid: me,
        recipientUid: friend,
        settings: settings(5),
        questions: questions(5),
      );

      final saved = (await db.collection('challenges').get()).docs.single;
      expect(saved['senderUid'], me);
      expect(saved['recipientUid'], friend);
      expect(saved['category'], 'Science');
      expect(saved['questions'], hasLength(5));
      expect((saved['questions'] as List).first, questions(1).first.toSharedJson());
    });

    test('rejects challenging yourself', () async {
      await expectLater(
        store.send(
          senderUid: me,
          recipientUid: me,
          settings: settings(5),
          questions: questions(5),
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test('rejects a friend code nobody has enabled', () async {
      await expectLater(
        store.send(
          senderUid: me,
          recipientUid: friend,
          settings: settings(5),
          questions: questions(5),
        ),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('No player found'),
          ),
        ),
      );
      expect((await db.collection('challenges').get()).docs, isEmpty);
    });

    test('rejects a round with fewer questions than chosen', () async {
      await store.enableFriendCode(friend);

      await expectLater(
        store.send(
          senderUid: me,
          recipientUid: friend,
          settings: settings(10),
          questions: questions(5),
        ),
        throwsA(isA<FormatException>()),
      );
    });
  });

  test('loadInbox lists sent and received challenges, newest first', () async {
    await addChallenge('old', createdAt: DateTime(2026, 12, 1));
    await addChallenge(
      'new',
      sender: friend,
      recipient: me,
      createdAt: DateTime(2026, 12, 15),
    );
    await addChallenge(
      'other',
      sender: friend,
      recipient: 'someoneelseeeeeeeeeeeeeeeee3',
    );

    final inbox = await store.loadInbox(me);

    expect(inbox.map((challenge) => challenge.id), ['new', 'old']);
    expect(inbox.first.questionCount, 5);
  });

  group('loadQuestions', () {
    test('returns the stored questions', () async {
      await addChallenge('c1', questionCount: 6);

      final loaded = await store.loadQuestions('c1');

      expect(loaded, hasLength(6));
      expect(loaded.first.correctAnswer, 'Right 0');
    });

    test('rejects a challenge with too few questions', () async {
      await addChallenge('c1', questionCount: 3);

      await expectLater(
        store.loadQuestions('c1'),
        throwsA(isA<FormatException>()),
      );
    });
  });

  test('loadScores reads each player’s attempt', () async {
    await addChallenge('c1');
    await db.doc('challenges/c1/attempts/$me').set({'points': 40});
    await db.doc('challenges/c1/attempts/$friend').set({'points': 55});

    expect(await store.loadScores('c1'), {me: 40, friend: 55});
  });
}
