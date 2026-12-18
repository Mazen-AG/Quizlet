import 'package:flutter/foundation.dart';

import '../data/local/daily_progress.dart';
import '../models/game_settings.dart';
import '../data/api/trivia_api.dart';

/// View-model of the daily challenge: today's category, its settings and
/// whether the player has already played it today.
class DailyChallengeViewModel extends ChangeNotifier {
  /// [store] and [clock] can be replaced in tests.
  DailyChallengeViewModel({
    required this.uid,
    DailyProgressStore? store,
    DateTime Function()? clock,
  }) : _injectedStore = store,
       _clock = clock ?? DateTime.now;

  static const questionCount = 10;

  final String uid;
  final DailyProgressStore? _injectedStore;
  final DateTime Function() _clock;
  late final DailyProgressStore _store =
      _injectedStore ?? DailyProgressStore();

  late Future<DailyProgress> progress = _store.load(uid);
  bool _disposed = false;

  DateTime get now => _clock();

  /// Every player gets the same category on the same day.
  static MapEntry<int, String> categoryFor(DateTime day) {
    final categories = TriviaApi.basicCategories.entries.toList();
    final date = DateTime.utc(day.year, day.month, day.day);
    final index =
        (date.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay) %
        categories.length;
    return categories[index];
  }

  MapEntry<int, String> get category => categoryFor(now);

  GameSettings get settings => GameSettings(
    category: category.value,
    categoryId: category.key,
    difficulty: 'Any difficulty',
    questionCount: questionCount,
    playerNames: const [],
  );

  bool playedToday(DailyProgress value) => value.playedToday(now);

  /// Loads the progress again, after an error or a finished round.
  void refresh() {
    progress = _store.load(uid);
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
