import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../data/firebase/challenge_store.dart';
import '../models/game_settings.dart';
import '../data/api/trivia_api.dart';
import '../repositories/trivia_repository.dart';

/// View-model of the friend challenges list: the received and sent
/// challenges, the friend code and sending a new challenge.
class ChallengesViewModel extends ChangeNotifier {
  /// [store] and [trivia] can be replaced in tests.
  ChallengesViewModel(this.uid, {ChallengeStore? store, TriviaRepository? trivia})
    : _injectedStore = store,
      _injectedTrivia = trivia;

  final String uid;
  final ChallengeStore? _injectedStore;
  final TriviaRepository? _injectedTrivia;
  late final ChallengeStore _store =
      _injectedStore ?? ChallengeStore(FirebaseFirestore.instance);
  late final TriviaRepository _trivia = _injectedTrivia ?? TriviaRepository();

  late Stream<List<FriendChallenge>> inbox = _store.watchInbox(uid);

  /// True shows the challenges the player sent, false the ones received.
  bool showSent = false;

  /// True while the friend code is saved or a challenge is sent.
  bool busy = false;

  bool _disposed = false;

  /// The challenges of the selected tab.
  List<FriendChallenge> visible(List<FriendChallenge> all) => all
      .where(
        (challenge) => showSent
            ? challenge.senderUid == uid
            : challenge.recipientUid == uid,
      )
      .toList();

  void selectSent(bool sent) {
    if (showSent == sent) return;
    showSent = sent;
    _notify();
  }

  /// Listens to the challenges again after a failed load.
  void retry() {
    inbox = _store.watchInbox(uid);
    _notify();
  }

  /// Returns an error message, or null if [code] is a friend's code.
  String? validateFriendCode(String code) {
    if (code == uid) return 'Enter your friend’s code.';
    if (!ChallengeStore.isFriendCode(code)) return 'Enter a valid friend code.';
    return null;
  }

  /// Lets friends send challenges to this player. Returns false on failure.
  Future<bool> enableFriendCode() async {
    _setBusy(true);
    try {
      await _store.enableFriendCode(uid);
      return true;
    } catch (_) {
      return false;
    } finally {
      _setBusy(false);
    }
  }

  /// Loads a round with [settings] and sends it to [friendUid].
  /// Returns the message to show the player.
  Future<String> send(String friendUid, GameSettings settings) async {
    _setBusy(true);
    try {
      final round = await _trivia.loadRound(settings);
      await _store.send(
        senderUid: uid,
        recipientUid: friendUid,
        settings: settings,
        questions: round.questions,
      );
      showSent = true;
      return 'Challenge sent.';
    } on TriviaException catch (error) {
      return error.message;
    } on FormatException catch (error) {
      return error.message;
    } catch (_) {
      return 'Could not send the challenge. Try again online.';
    } finally {
      _setBusy(false);
    }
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
