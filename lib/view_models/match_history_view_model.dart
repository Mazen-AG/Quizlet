import 'package:flutter/foundation.dart';

import '../data/local/match_history_store.dart';
import '../models/match_result.dart';

/// View-model of the match history: the saved rounds of one player and
/// opening a round to review it.
class MatchHistoryViewModel extends ChangeNotifier {
  /// [store] can be replaced in tests.
  MatchHistoryViewModel({required this.ownerUid, MatchHistoryStore? store})
    : _store = store ?? MatchHistoryStore.instance;

  final String ownerUid;
  final MatchHistoryStore _store;

  late Future<List<MatchSummary>> matches = _store.loadHistory(ownerUid);

  /// The match being opened, so its row can show a spinner.
  String? openingId;

  bool _disposed = false;

  static String titleOf(MatchSummary match) =>
      match.isSample ? 'Sample round' : match.category;

  static String playersOf(MatchSummary match) =>
      match.playerCount == 1 ? 'Solo' : '${match.playerCount} players';

  void refresh() {
    matches = _store.loadHistory(ownerUid);
    _notify();
  }

  /// Loads every answer of [summary]. Returns null if another match is
  /// already opening; throws if it cannot be loaded.
  Future<MatchResult?> open(MatchSummary summary) async {
    if (openingId != null) return null;
    openingId = summary.id;
    _notify();
    try {
      return await _store.loadMatch(ownerUid, summary.id);
    } finally {
      openingId = null;
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
