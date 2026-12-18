import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

enum AuthMode { signIn, register, resetPassword }

/// View-model of the login form: which form is shown (sign in, register or
/// reset password), the Firebase Authentication calls and their messages.
class LoginViewModel extends ChangeNotifier {
  /// [auth] can be replaced in tests.
  LoginViewModel({FirebaseAuth? auth}) : _injectedAuth = auth;

  final FirebaseAuth? _injectedAuth;
  late final FirebaseAuth _auth = _injectedAuth ?? FirebaseAuth.instance;

  AuthMode mode = AuthMode.signIn;
  bool loading = false;
  String? error;

  /// True after a reset link was requested, to show a confirmation.
  bool resetRequested = false;

  bool _disposed = false;

  String get title => switch (mode) {
    AuthMode.signIn => 'Welcome Back',
    AuthMode.register => 'Create an account',
    AuthMode.resetPassword => 'Reset your password',
  };

  String get buttonLabel => switch (mode) {
    AuthMode.signIn => 'Sign in',
    AuthMode.register => 'Register',
    AuthMode.resetPassword => 'Send reset link',
  };

  void showMode(AuthMode value) {
    mode = value;
    error = null;
    resetRequested = false;
    _notify();
  }

  /// Hides the last error or confirmation once the player types again.
  void clearFeedback() {
    if (error == null && !resetRequested) return;
    error = null;
    resetRequested = false;
    _notify();
  }

  String? validatePassword(String? value) {
    if (value == null || value.isEmpty) return 'Password is required';
    if (mode == AuthMode.register && value.length < 8) {
      return 'Use at least 8 characters';
    }
    return null;
  }

  /// Signs in, registers or sends a reset link, depending on [mode].
  Future<void> submit({required String email, required String password}) {
    final address = email.trim();
    return _run(() async {
      switch (mode) {
        case AuthMode.signIn:
          await _auth.signInWithEmailAndPassword(
            email: address,
            password: password,
          );
        case AuthMode.register:
          await _auth.createUserWithEmailAndPassword(
            email: address,
            password: password,
          );
        case AuthMode.resetPassword:
          try {
            await _auth.sendPasswordResetEmail(email: address);
          } on FirebaseAuthException catch (problem) {
            // Do not reveal whether an account uses this email.
            if (problem.code != 'user-not-found') rethrow;
          }
          mode = AuthMode.signIn;
          resetRequested = true;
      }
    });
  }

  Future<void> continueAsGuest() => _run(_auth.signInAnonymously);

  Future<void> _run(Future<void> Function() action) async {
    if (loading) return;
    loading = true;
    error = null;
    resetRequested = false;
    _notify();
    try {
      await action();
    } on FirebaseAuthException catch (problem) {
      error = messageFor(problem.code);
    } finally {
      loading = false;
      _notify();
    }
  }

  /// A message the player understands for a Firebase Authentication error.
  static String messageFor(String code) => switch (code) {
    'invalid-credential' ||
    'invalid-login-credentials' ||
    'user-not-found' ||
    'wrong-password' => 'Email or password is incorrect.',
    'invalid-email' => 'Enter a valid email.',
    'email-already-in-use' =>
      'That email is already registered. Sign in instead.',
    'weak-password' => 'Choose a stronger password.',
    'network-request-failed' => 'Check your connection and try again.',
    'too-many-requests' => 'Too many attempts. Try again later.',
    'user-disabled' => 'This account is disabled.',
    'operation-not-allowed' => 'This sign-in option is unavailable.',
    _ => 'Could not complete the request. Try again.',
  };

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
