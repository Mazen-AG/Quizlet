import 'package:flutter/foundation.dart' hide Category;

import '../core/network/app_exception.dart';
import '../data/models/models.dart';
import '../data/repositories/match_repository.dart';
import '../data/repositories/social_repository.dart';
import '../data/repositories/trivia_repository.dart';

/// Sends a challenge: fetches a question set, stores it in Firestore for the
/// friend, and returns settings so the sender plays the same set first.
class ChallengeViewModel extends ChangeNotifier {
  ChallengeViewModel({
    required TriviaRepository trivia,
    required ChallengeRepository challenges,
    required MatchRepository matches,
    required this.player,
  }) : _trivia = trivia,
       _challenges = challenges,
       _matches = matches;

  final TriviaRepository _trivia;
  final ChallengeRepository _challenges;
  final MatchRepository _matches;
  final PlayerProfile player;

  bool _busy = false;
  String? _error;

  bool get busy => _busy;
  String? get error => _error;

  Future<GameSettings?> send({
    required String friendNickname,
    required GameSettings base,
  }) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final questions = await _trivia.onlineQuestions(base);
      final challenge = await _challenges.send(
        from: player,
        friendNickname: friendNickname,
        categoryName: base.category.name,
        questions: questions,
      );
      return settingsFor(challenge);
    } on AppException catch (error) {
      _error = error.message;
      return null;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Settings to play a received challenge, or null if it was already
  /// played (only the first completed attempt counts).
  Future<GameSettings?> accept(Challenge challenge) async {
    if (challenge.hasPlayed(player.id) ||
        await _matches.hasPlayedChallenge(player.id, challenge.id)) {
      _error = 'You already played this challenge. Only the first try counts.';
      notifyListeners();
      return null;
    }
    return settingsFor(challenge);
  }

  static GameSettings settingsFor(Challenge challenge) => GameSettings(
    mode: GameMode.challenge,
    questionCount: challenge.questions.length,
    fixedQuestions: challenge.questions,
    challengeId: challenge.id,
    title: 'Challenge: ${challenge.fromNickname} vs ${challenge.toNickname}',
  );
}
