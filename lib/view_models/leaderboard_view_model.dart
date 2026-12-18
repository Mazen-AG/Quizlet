import 'dart:async';

import 'package:flutter/foundation.dart';

import '../repositories/leaderboard_repository.dart';
import '../core/leaderboard_week.dart';
import 'score_sync_controller.dart';

class LeaderboardViewModel extends ChangeNotifier {
  /// [repository] can be replaced in tests.
  LeaderboardViewModel(this._sync, {LeaderboardRepository? repository})
    : uid = _sync.ownerUid,
      _repository = repository ?? LeaderboardRepository() {
    if (uid == null) return;
    _hadPendingScores = _sync.pendingCount > 0;
    _sync.addListener(_checkUploads);
    refresh();
  }

  final ScoreSyncController _sync;
  final String? uid;
  final LeaderboardRepository _repository;
  bool _hadPendingScores = false;
  int _request = 0;
  Timer? _weeklyReset;

  bool weekly = false;
  bool loading = false;
  bool failed = false;
  List<RankedPlayer>? _global;
  List<RankedPlayer> players = const [];

  RankedPlayer? get worldRank =>
      _global?.where((row) => row.uid == uid).firstOrNull;
  int? get total => _global == null ? null : worldRank?.points ?? 0;

  void _checkUploads() {
    if (_sync.ownerUid != uid) return;
    final pending = _sync.pendingCount > 0;
    if (_hadPendingScores && !pending) {
      _global = null;
      refresh();
    }
    _hadPendingScores = pending;
  }

  void select(bool showWeekly) {
    if (weekly == showWeekly) return;
    weekly = showWeekly;
    refresh();
  }

  Future<void> refresh() async {
    final id = uid;
    if (id == null) return;
    _weeklyReset?.cancel();
    if (weekly) {
      _weeklyReset = Timer(untilNextWeek(DateTime.now()), refresh);
    }
    final request = ++_request;
    loading = true;
    failed = false;
    notifyListeners();
    try {
      const timeout = Duration(seconds: 25);
      if (!weekly || _global == null) {
        final global = await _repository
            .load(id, weekly: false)
            .timeout(timeout);
        if (request != _request) return;
        _global = global;
      }
      final rows = weekly
          ? await _repository.load(id, weekly: true).timeout(timeout)
          : _global!;
      if (request != _request) return;
      players = rows;
    } catch (_) {
      if (request != _request) return;
      failed = true;
    }
    loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _request++;
    _weeklyReset?.cancel();
    _sync.removeListener(_checkUploads);
    super.dispose();
  }
}
