import 'package:firebase_auth/firebase_auth.dart' as fb;

import '../../../core/network/app_exception.dart';

/// The signed-in account, independent of Firebase types.
class AuthUser {
  const AuthUser({required this.uid, this.email, this.isAnonymous = false});

  final String uid;
  final String? email;
  final bool isAnonymous;
}

/// Sign-in operations. Implemented by Firebase Authentication in the app and
/// by fakes in tests.
abstract class AuthSource {
  bool get isAvailable;
  AuthUser? get currentUser;
  Stream<AuthUser?> authStateChanges();
  Future<AuthUser> signIn(String email, String password);
  Future<AuthUser> register(String email, String password);
  Future<AuthUser> signInAnonymously();
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}

/// [AuthSource] backed by Firebase Authentication (free Spark plan).
class FirebaseAuthSource implements AuthSource {
  FirebaseAuthSource([fb.FirebaseAuth? auth])
    : _auth = auth ?? fb.FirebaseAuth.instance;

  final fb.FirebaseAuth _auth;

  @override
  bool get isAvailable => true;

  static AuthUser? _map(fb.User? user) => user == null
      ? null
      : AuthUser(
          uid: user.uid,
          email: user.email,
          isAnonymous: user.isAnonymous,
        );

  @override
  AuthUser? get currentUser => _map(_auth.currentUser);

  @override
  Stream<AuthUser?> authStateChanges() => _auth.authStateChanges().map(_map);

  @override
  Future<AuthUser> signIn(String email, String password) => _guard(() async {
    final result = await _auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    return _map(result.user)!;
  });

  @override
  Future<AuthUser> register(String email, String password) => _guard(() async {
    final result = await _auth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );
    return _map(result.user)!;
  });

  @override
  Future<AuthUser> signInAnonymously() => _guard(() async {
    final result = await _auth.signInAnonymously();
    return _map(result.user)!;
  });

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  @override
  Future<void> signOut() => _auth.signOut();

  /// Turns Firebase error codes into friendly messages.
  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on fb.FirebaseAuthException catch (error) {
      throw AuthException(messageFor(error.code));
    }
  }

  static String messageFor(String code) => switch (code) {
    'invalid-email' => 'That email address is not valid.',
    'user-disabled' => 'This account has been disabled.',
    'user-not-found' ||
    'wrong-password' ||
    'invalid-credential' => 'Wrong email or password.',
    'email-already-in-use' => 'An account already uses this email.',
    'weak-password' => 'Choose a stronger password (8+ characters).',
    'network-request-failed' => 'No connection. Check your internet.',
    'too-many-requests' => 'Too many attempts. Try again later.',
    'operation-not-allowed' =>
      'This sign-in method is not enabled in the Firebase console.',
    _ => 'Sign-in failed ($code).',
  };
}

/// Used when Firebase is not configured: only offline guest play works.
class UnavailableAuthSource implements AuthSource {
  @override
  bool get isAvailable => false;

  @override
  AuthUser? get currentUser => null;

  @override
  Stream<AuthUser?> authStateChanges() => Stream.value(null);

  Never _fail() => throw const AuthException(
    'Online accounts are not set up in this build. Continue as a guest.',
  );

  @override
  Future<AuthUser> signIn(String email, String password) async => _fail();

  @override
  Future<AuthUser> register(String email, String password) async => _fail();

  @override
  Future<AuthUser> signInAnonymously() async => _fail();

  @override
  Future<void> sendPasswordReset(String email) async => _fail();

  @override
  Future<void> signOut() async {}
}
