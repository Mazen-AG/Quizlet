import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/firebase/challenge_store.dart';
import '../core/game_engine.dart';
import '../data/local/pending_score_store.dart';
import '../models/trivia_question.dart';

/// View-model of one friend challenge: its details, both scores and whether
/// the player's own attempt is still waiting to sync.
class ChallengeDetailsViewModel extends ChangeNotifier {
  /// [store] and [pendingScores] can be replaced in tests.
  ChallengeDetailsViewModel({
    required this.id,
    required this.uid,
    ChallengeStore? store,
    PendingScoreStore? pendingScores,
  }) : _injectedStore = store,
       _pendingScores = pendingScores ?? PendingScoreStore();

  final String id;
  final String uid;
  final ChallengeStore? _injectedStore;
  final PendingScoreStore _pendingScores;
  late final ChallengeStore _store =
      _injectedStore ?? ChallengeStore(FirebaseFirestore.instance);

  late final Stream<FriendChallenge?> challenge = _store.watchChallenge(id);
  late final Stream<Map<String, int>> scores = _store.watchScores(id);

  /// Whether the player finished this challenge but the score is not
  /// uploaded yet. A second attempt is not allowed meanwhile.
  late Future<bool> pending = _hasPendingScore();

  /// True while the player is on the question screen for this challenge.
  bool playing = false;

  bool _disposed = false;

  Future<bool> _hasPendingScore() async {
    final queued = await _pendingScores.load(uid);
    return queued.any((score) => score.challengeId == id);
  }

  /// Checks the saved attempt again, for example after a round is saved.
  void refreshPending() {
    pending = _hasPendingScore();
    _notify();
  }

  void setPlaying(bool value) {
    playing = value;
    if (!value) pending = _hasPendingScore();
    _notify();
  }

  Future<List<TriviaQuestion>> loadQuestions() => _store.loadQuestions(id);

  /// The player's and the friend's points, null while not played yet.
  ({int? yours, int? theirs}) scoresFor(
    FriendChallenge challenge,
    Map<String, int> scores,
  ) {
    final otherUid = challenge.senderUid == uid
        ? challenge.recipientUid
        : challenge.senderUid;
    return (yours: scores[uid], theirs: scores[otherUid]);
  }

  /// The result text once both players have finished.
  String outcome(int yours, int theirs) => compareChallenge(yours, theirs).label;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
