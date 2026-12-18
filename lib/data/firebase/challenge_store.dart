import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/game_settings.dart';
import '../../models/trivia_question.dart';

class FriendChallenge {
  const FriendChallenge({
    required this.id,
    required this.senderUid,
    required this.recipientUid,
    required this.category,
    required this.difficulty,
    required this.questionCount,
    required this.createdAt,
  });

  factory FriendChallenge.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;
    return FriendChallenge(
      id: doc.id,
      senderUid: data['senderUid'] as String,
      recipientUid: data['recipientUid'] as String,
      category: data['category'] as String,
      difficulty: data['difficulty'] as String,
      questionCount: (data['questions'] as List).length,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  final String id;
  final String senderUid;
  final String recipientUid;
  final String category;
  final String difficulty;
  final int questionCount;
  final DateTime? createdAt;

  GameSettings get settings => GameSettings(
    category: category,
    difficulty: difficulty,
    questionCount: questionCount,
    playerNames: const [],
  );
}

class ChallengeStore {
  const ChallengeStore(this._db);

  final FirebaseFirestore _db;
  static const _online = GetOptions(source: Source.server);
  static const _timeout = Duration(seconds: 12);

  CollectionReference<Map<String, dynamic>> get _challenges =>
      _db.collection('challenges');

  static bool isFriendCode(String value) =>
      RegExp(r'^[a-zA-Z0-9]{20,128}$').hasMatch(value);

  Future<void> enableFriendCode(String uid) => _db
      .collection('challenge_players')
      .doc(uid)
      .set({'active': true})
      .timeout(_timeout);

  Future<void> send({
    required String senderUid,
    required String recipientUid,
    required GameSettings settings,
    required List<TriviaQuestion> questions,
  }) async {
    if (!isFriendCode(recipientUid) || senderUid == recipientUid) {
      throw const FormatException('Enter your friend’s code.');
    }
    if (questions.length != settings.questionCount) {
      throw const FormatException(
        'Could not get the selected number of questions.',
      );
    }
    final friend = _db.collection('challenge_players').doc(recipientUid);
    final challenge = _challenges.doc();
    await _db.runTransaction<void>((transaction) async {
      if (!(await transaction.get(friend)).exists) {
        throw const FormatException('No player found for that friend code.');
      }
      transaction.set(challenge, {
        'senderUid': senderUid,
        'recipientUid': recipientUid,
        'category': settings.category,
        'difficulty': settings.difficulty,
        'questions': [
          for (final question in questions) question.toSharedJson(),
        ],
        'createdAt': FieldValue.serverTimestamp(),
      });
    }, timeout: _timeout);
  }

  Query<Map<String, dynamic>> _forPlayer(String uid) => _challenges.where(
    Filter.or(
      Filter('senderUid', isEqualTo: uid),
      Filter('recipientUid', isEqualTo: uid),
    ),
  );

  List<FriendChallenge> _readList(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) {
    final challenges = snapshot.docs.map(FriendChallenge.fromDoc).toList();
    challenges.sort(
      (a, b) => (b.createdAt?.millisecondsSinceEpoch ?? 0).compareTo(
        a.createdAt?.millisecondsSinceEpoch ?? 0,
      ),
    );
    return challenges;
  }

  Stream<List<FriendChallenge>> watchInbox(String uid) =>
      _forPlayer(uid).snapshots().map(_readList);

  Future<List<FriendChallenge>> loadInbox(String uid) async =>
      _readList(await _forPlayer(uid).get(_online).timeout(_timeout));

  Stream<FriendChallenge?> watchChallenge(String id) => _challenges
      .doc(id)
      .snapshots()
      .map((doc) => doc.exists ? FriendChallenge.fromDoc(doc) : null);

  Future<List<TriviaQuestion>> loadQuestions(String id) async {
    final doc = await _challenges.doc(id).get();
    final questions = doc.data()?['questions'];
    if (questions is! List || questions.length < 5 || questions.length > 50) {
      throw const FormatException('Could not open the challenge questions.');
    }
    return questions.map(TriviaQuestion.fromSharedJson).toList();
  }

  CollectionReference<Map<String, dynamic>> _attempts(String id) =>
      _challenges.doc(id).collection('attempts');

  Map<String, int> _readScores(QuerySnapshot<Map<String, dynamic>> snapshot) =>
      {for (final doc in snapshot.docs) doc.id: doc.data()['points'] as int};

  Stream<Map<String, int>> watchScores(String id) =>
      _attempts(id).snapshots().map(_readScores);

  Future<Map<String, int>> loadScores(String id) async =>
      _readScores(await _attempts(id).get(_online).timeout(_timeout));
}
