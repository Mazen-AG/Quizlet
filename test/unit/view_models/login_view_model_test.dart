import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quizlet/view_models/login_view_model.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUserCredential extends Mock implements UserCredential {}

void main() {
  late MockFirebaseAuth auth;
  late LoginViewModel model;

  setUp(() {
    auth = MockFirebaseAuth();
    model = LoginViewModel(auth: auth);
    when(
      () => auth.signInWithEmailAndPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => MockUserCredential());
    when(
      () => auth.createUserWithEmailAndPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => MockUserCredential());
    when(
      () => auth.sendPasswordResetEmail(email: any(named: 'email')),
    ).thenAnswer((_) async {});
    when(
      () => auth.signInAnonymously(),
    ).thenAnswer((_) async => MockUserCredential());
  });

  tearDown(() => model.dispose());

  test('starts on the sign-in form', () {
    expect(model.mode, AuthMode.signIn);
    expect(model.title, 'Welcome Back');
    expect(model.buttonLabel, 'Sign in');
  });

  test('switching forms clears the last message', () async {
    when(
      () => auth.signInWithEmailAndPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenThrow(FirebaseAuthException(code: 'wrong-password'));
    await model.submit(email: 'me@example.com', password: 'x');
    expect(model.error, isNotNull);

    model.showMode(AuthMode.register);

    expect(model.error, isNull);
    expect(model.title, 'Create an account');
    expect(model.buttonLabel, 'Register');
  });

  group('validatePassword', () {
    test('requires a password', () {
      expect(model.validatePassword(''), 'Password is required');
    });

    test('accepts any password to sign in', () {
      expect(model.validatePassword('short'), isNull);
    });

    test('needs 8 characters to register', () {
      model.showMode(AuthMode.register);

      expect(model.validatePassword('short'), 'Use at least 8 characters');
      expect(model.validatePassword('longenough'), isNull);
    });
  });

  test('signs in with the trimmed email', () async {
    await model.submit(email: '  me@example.com ', password: 'secret');

    verify(
      () => auth.signInWithEmailAndPassword(
        email: 'me@example.com',
        password: 'secret',
      ),
    ).called(1);
    expect(model.loading, isFalse);
    expect(model.error, isNull);
  });

  test('is loading while the request runs', () async {
    final states = <bool>[];
    model.addListener(() => states.add(model.loading));

    await model.submit(email: 'me@example.com', password: 'secret');

    expect(states, [true, false]);
  });

  test('registers a new account', () async {
    model.showMode(AuthMode.register);

    await model.submit(email: 'me@example.com', password: 'longenough');

    verify(
      () => auth.createUserWithEmailAndPassword(
        email: 'me@example.com',
        password: 'longenough',
      ),
    ).called(1);
  });

  group('reset password', () {
    test('sends the link and returns to sign in', () async {
      model.showMode(AuthMode.resetPassword);

      await model.submit(email: 'me@example.com', password: '');

      verify(
        () => auth.sendPasswordResetEmail(email: 'me@example.com'),
      ).called(1);
      expect(model.mode, AuthMode.signIn);
      expect(model.resetRequested, isTrue);
    });

    test('does not reveal that no account uses the email', () async {
      when(
        () => auth.sendPasswordResetEmail(email: any(named: 'email')),
      ).thenThrow(FirebaseAuthException(code: 'user-not-found'));
      model.showMode(AuthMode.resetPassword);

      await model.submit(email: 'nobody@example.com', password: '');

      expect(model.error, isNull);
      expect(model.resetRequested, isTrue);
    });

    test('shows other errors', () async {
      when(
        () => auth.sendPasswordResetEmail(email: any(named: 'email')),
      ).thenThrow(FirebaseAuthException(code: 'network-request-failed'));
      model.showMode(AuthMode.resetPassword);

      await model.submit(email: 'me@example.com', password: '');

      expect(model.error, 'Check your connection and try again.');
      expect(model.mode, AuthMode.resetPassword);
    });
  });

  test('continues as a guest', () async {
    await model.continueAsGuest();

    verify(() => auth.signInAnonymously()).called(1);
  });

  test('clearFeedback hides the message once the player types', () async {
    when(
      () => auth.signInAnonymously(),
    ).thenThrow(FirebaseAuthException(code: 'operation-not-allowed'));
    await model.continueAsGuest();
    expect(model.error, 'This sign-in option is unavailable.');

    model.clearFeedback();

    expect(model.error, isNull);
  });

  group('messageFor', () {
    test('wrong credentials share one message', () {
      for (final code in [
        'invalid-credential',
        'invalid-login-credentials',
        'user-not-found',
        'wrong-password',
      ]) {
        expect(
          LoginViewModel.messageFor(code),
          'Email or password is incorrect.',
        );
      }
    });

    test('explains common problems', () {
      expect(
        LoginViewModel.messageFor('email-already-in-use'),
        contains('already registered'),
      );
      expect(LoginViewModel.messageFor('weak-password'), contains('stronger'));
      expect(LoginViewModel.messageFor('too-many-requests'), contains('later'));
    });

    test('has a general message for unknown codes', () {
      expect(
        LoginViewModel.messageFor('something-new'),
        'Could not complete the request. Try again.',
      );
    });
  });
}
