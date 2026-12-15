import 'package:flutter/foundation.dart' hide Category;

import '../core/network/app_exception.dart';
import '../data/models/models.dart';
import '../data/repositories/auth_repository.dart';

enum SessionStatus { unknown, signedOut, signedIn }

/// Who is playing. Used by the auth screens and read by every other screen.
class SessionViewModel extends ChangeNotifier {
  SessionViewModel(this._auth);

  final AuthRepository _auth;

  SessionStatus _status = SessionStatus.unknown;
  PlayerProfile? _player;
  bool _busy = false;
  String? _error;

  SessionStatus get status => _status;
  PlayerProfile? get player => _player;
  bool get busy => _busy;
  String? get error => _error;
  bool get onlineAccountsAvailable => _auth.onlineAccountsAvailable;

  Future<void> restore() async {
    try {
      _player = await _auth.restoreSession();
    } catch (_) {
      _player = null;
    }
    _status = _player == null
        ? SessionStatus.signedOut
        : SessionStatus.signedIn;
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) =>
      _run(() => _auth.signIn(email, password));

  Future<bool> register(String email, String password, String nickname) => _run(
    () => _auth.register(email: email, password: password, nickname: nickname),
  );

  Future<bool> continueAsGuest() => _run(_auth.continueAsGuest);

  Future<bool> changeNickname(String nickname) {
    final player = _player;
    if (player == null) return Future.value(false);
    return _run(() => _auth.changeNickname(player, nickname));
  }

  /// Returns null on success, or the error message.
  Future<String?> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordReset(email);
      return null;
    } on AppException catch (error) {
      return error.message;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
    _player = null;
    _status = SessionStatus.signedOut;
    notifyListeners();
  }

  void clearError() {
    _error = null;
    notifyListeners();
  }

  Future<bool> _run(Future<PlayerProfile> Function() action) async {
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      _player = await action();
      _status = SessionStatus.signedIn;
      return true;
    } on AppException catch (error) {
      _error = error.message;
      return false;
    } catch (error) {
      _error = 'Something went wrong: $error';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }
}
