import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/local/question_pack_store.dart';
import '../data/firebase/shared_question_pack_store.dart';

typedef PackSummary = ({int id, String title, int questionCount});

/// View-model of the question packs list: loading, sharing and importing
/// packs. Navigation and dialogs stay in the screen.
class QuestionPacksViewModel extends ChangeNotifier {
  /// [store] and [sharedStore] can be replaced in tests.
  QuestionPacksViewModel({
    required this.ownerUid,
    required this.canShare,
    QuestionPackStore? store,
    SharedQuestionPackStore? sharedStore,
  }) : _store = store ?? QuestionPackStore(),
       _injectedShared = sharedStore;

  final String ownerUid;

  /// Guests can play their own packs but cannot share or import them.
  final bool canShare;
  final QuestionPackStore _store;
  final SharedQuestionPackStore? _injectedShared;
  late final SharedQuestionPackStore _shared =
      _injectedShared ?? SharedQuestionPackStore(FirebaseFirestore.instance);

  late Future<List<PackSummary>> packs = _store.list(ownerUid);

  /// True while an action runs, so a second one cannot start.
  bool busy = false;

  bool _disposed = false;

  void refresh() {
    packs = _store.list(ownerUid);
    _notify();
  }

  Future<QuestionPack> loadPack(int id) async {
    final pack = await _store.load(ownerUid, id);
    if (pack == null) {
      throw const FormatException('This pack could not be found.');
    }
    return pack;
  }

  /// Runs [action] while [busy] is true. Returns the message to show if it
  /// failed, or null if it worked or another action was already running.
  Future<String?> run(
    Future<void> Function() action, {
    required String failureMessage,
  }) async {
    if (busy) return null;
    _setBusy(true);
    try {
      await action();
      return null;
    } on FormatException catch (error) {
      return error.message;
    } on ArgumentError catch (error) {
      return error.message.toString();
    } catch (_) {
      return failureMessage;
    } finally {
      _setBusy(false);
    }
  }

  /// Uploads pack [id] and returns its share code.
  Future<String> publish(int id) async {
    if (!canShare) {
      throw const FormatException('Sign in with an account to share packs.');
    }
    final pack = await loadPack(id);
    return _shared.publish(pack, ownerUid: ownerUid);
  }

  /// Saves a copy of the shared pack with [code] and reloads the list.
  Future<void> importPack(String code) async {
    if (!canShare) {
      throw const FormatException(
        'Sign in with an account to import shared packs.',
      );
    }
    final pack = await _shared.fetch(code);
    await _store.save(
      ownerUid: ownerUid,
      title: pack.title,
      questions: pack.questions,
    );
    refresh();
  }

  void _setBusy(bool value) {
    busy = value;
    _notify();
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
