import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart' hide Category;

import '../../data/models/models.dart';
import '../../data/sources/local/match_dao.dart';
import '../../data/sources/remote/cloud_source.dart';
import '../network/app_exception.dart';

/// The app's own offline queue worker.
///
/// Results played offline are written to `pending_scores` together with the
/// match. This service uploads them when the connection comes back (it
/// listens to connectivity changes), at start-up, and after every game.
/// Firestore's own offline cache is not relied on.
///
/// Each kind has its own conflict rule, applied by [CloudSource]:
/// * score – match id is the idempotency key, so a retry never counts twice;
/// * challenge result – only the first completed attempt is kept;
/// * pack – last writer wins by `updated_at`.
class SyncService extends ChangeNotifier {
  SyncService({
    required MatchDao queue,
    required CloudSource cloud,
    Stream<bool>? onlineChanges,
  }) : _queue = queue,
       _cloud = cloud {
    _subscription = (onlineChanges ?? _connectivityStream()).listen((online) {
      _online = online;
      notifyListeners();
      if (online) unawaited(flush());
    });
  }

  final MatchDao _queue;
  final CloudSource _cloud;
  StreamSubscription<bool>? _subscription;

  bool _online = true;
  bool _syncing = false;
  int _pendingCount = 0;
  DateTime? _lastSync;
  String? _lastError;

  bool get isOnline => _online;
  bool get isSyncing => _syncing;
  int get pendingCount => _pendingCount;
  DateTime? get lastSync => _lastSync;
  String? get lastError => _lastError;

  static Stream<bool> _connectivityStream() {
    return Connectivity().onConnectivityChanged.map(
      (results) => results.any((result) => result != ConnectivityResult.none),
    );
  }

  Future<void> refreshCount() async {
    _pendingCount = await _queue.pendingCount();
    notifyListeners();
  }

  /// Uploads everything in the queue, oldest first. Stops at the first
  /// connection error and keeps the rest for next time.
  Future<void> flush() async {
    if (_syncing) return;
    if (!_cloud.isAvailable) return refreshCount();
    _syncing = true;
    _lastError = null;
    notifyListeners();
    try {
      for (final change in await _queue.pending()) {
        try {
          await _upload(change);
          // Uploaded, or the server already had it: either way it is done.
          await _queue.removePending(change.id);
        } on OfflineException catch (error) {
          _lastError = error.message;
          break;
        } on AppException catch (error) {
          _lastError = error.message;
          await _queue.markPendingFailed(change.id, error.message);
        }
      }
      _lastSync = DateTime.now();
    } finally {
      _syncing = false;
      await refreshCount();
    }
  }

  Future<void> _upload(PendingChange change) async {
    switch (change.kind) {
      case PendingKind.score:
        await _cloud.uploadScore(ScoreUpload.fromMap(change.payload));
      case PendingKind.challengeResult:
        await _cloud.submitChallengeAttempt(
          change.payload['challenge_id'] as String,
          ChallengeAttempt.fromMap(
            Map<String, dynamic>.from(change.payload['attempt'] as Map),
          ),
        );
      case PendingKind.packUpsert:
        await _cloud.upsertPack(QuestionPack.fromMap(change.payload));
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
