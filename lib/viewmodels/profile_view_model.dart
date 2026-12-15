import 'package:flutter/foundation.dart' hide Category;

import '../core/network/app_exception.dart';
import '../data/models/models.dart';
import '../data/repositories/match_repository.dart';
import '../data/repositories/social_repository.dart';
import 'challenge_view_model.dart';

/// A list that loads on its own, with its own error message.
class AsyncList<T> {
  const AsyncList({this.items = const [], this.loading = false, this.error});

  final List<T> items;
  final bool loading;
  final String? error;
}

/// Leaderboards, challenges, match history and accuracy for the
/// Leaderboards & Profile screen.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel({
    required MatchRepository matches,
    required LeaderboardRepository leaderboards,
    required ChallengeRepository challenges,
    required this.player,
  }) : _matches = matches,
       _leaderboards = leaderboards,
       _challenges = challenges;

  final MatchRepository _matches;
  final LeaderboardRepository _leaderboards;
  final ChallengeRepository _challenges;
  final PlayerProfile player;

  AsyncList<LeaderboardEntry> global = const AsyncList();
  AsyncList<LeaderboardEntry> weekly = const AsyncList();
  AsyncList<Challenge> challenges = const AsyncList();
  AsyncList<MatchRecord> history = const AsyncList();
  AsyncList<CategoryAccuracy> accuracy = const AsyncList();
  int streak = 0;

  int get totalScore =>
      history.items.fold(0, (sum, match) => sum + match.totalScore);

  int get gamesPlayed => history.items.length;

  double get overallAccuracy {
    final answered = accuracy.items.fold(0, (sum, item) => sum + item.answered);
    final correct = accuracy.items.fold(0, (sum, item) => sum + item.correct);
    return answered == 0 ? 0 : correct / answered;
  }

  List<Challenge> get received =>
      challenges.items.where((c) => c.toId == player.id).toList();

  List<Challenge> get sent =>
      challenges.items.where((c) => c.fromId == player.id).toList();

  Future<void> loadAll() =>
      Future.wait([loadLocal(), loadLeaderboards(), loadChallenges()]);

  Future<void> loadLocal() async {
    history = const AsyncList(loading: true);
    accuracy = const AsyncList(loading: true);
    notifyListeners();
    history = AsyncList(items: await _matches.history(player.id));
    accuracy = AsyncList(items: await _matches.accuracy(player.id));
    streak = await _matches.streak(player.id);
    notifyListeners();
  }

  Future<void> loadLeaderboards() async {
    global = const AsyncList(loading: true);
    weekly = const AsyncList(loading: true);
    notifyListeners();
    global = await _load(_leaderboards.global);
    weekly = await _load(_leaderboards.weekly);
    notifyListeners();
  }

  Future<void> loadChallenges() async {
    if (player.isGuest) {
      challenges = const AsyncList(
        error: 'Sign in to send and receive challenges.',
      );
      notifyListeners();
      return;
    }
    challenges = const AsyncList(loading: true);
    notifyListeners();
    challenges = await _load(() => _challenges.forPlayer(player.id));
    notifyListeners();
  }

  /// Settings to play a received challenge, or null with a message when it
  /// was already played (only the first completed attempt counts).
  Future<(GameSettings?, String?)> playChallenge(Challenge challenge) async {
    if (challenge.hasPlayed(player.id) ||
        await _matches.hasPlayedChallenge(player.id, challenge.id)) {
      return (
        null,
        'You already played this challenge. Only the first try counts.',
      );
    }
    return (ChallengeViewModel.settingsFor(challenge), null);
  }

  Future<AsyncList<T>> _load<T>(Future<List<T>> Function() call) async {
    try {
      return AsyncList(items: await call());
    } on AppException catch (error) {
      return AsyncList(error: error.message);
    }
  }
}
