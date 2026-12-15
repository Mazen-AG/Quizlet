import 'package:flutter/foundation.dart' hide Category;

import '../data/models/models.dart';
import '../data/repositories/match_repository.dart';

/// Data for the Home screen: streak and the daily challenge.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel(this._matches, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final MatchRepository _matches;
  final DateTime Function() _clock;

  int _streak = 0;
  bool _dailyDone = false;
  bool _loading = false;

  int get streak => _streak;
  bool get dailyDone => _dailyDone;
  bool get loading => _loading;

  /// Today's daily challenge: the same category for everyone on a given day.
  /// Rotates through a fixed list of popular Open Trivia DB categories.
  Category get dailyCategory {
    const pool = [
      Category(id: 9, name: 'General Knowledge'),
      Category(id: 17, name: 'Science & Nature'),
      Category(id: 22, name: 'Geography'),
      Category(id: 23, name: 'History'),
      Category(id: 21, name: 'Sports'),
      Category(id: 11, name: 'Entertainment: Film'),
      Category(id: 18, name: 'Science: Computers'),
    ];
    final now = _clock();
    final dayNumber =
        DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/
        Duration.millisecondsPerDay;
    return pool[dayNumber % pool.length];
  }

  GameSettings get dailySettings => GameSettings(
    mode: GameMode.daily,
    category: dailyCategory,
    questionCount: 10,
    title: 'Daily challenge',
  );

  Future<void> load(PlayerProfile player) async {
    _loading = true;
    notifyListeners();
    try {
      _streak = await _matches.streak(player.id);
      _dailyDone = await _matches.playedDailyToday(player.id);
    } finally {
      _loading = false;
      notifyListeners();
    }
  }
}
