import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:quizlet/views/screens/login_screen.dart';

import '../helpers/question_harness.dart';

class MockFirebaseAuth extends Mock implements FirebaseAuth {}

class MockUserCredential extends Mock implements UserCredential {}

void main() {
  late MockFirebaseAuth auth;

  setUp(() {
    auth = MockFirebaseAuth();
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

  Future<void> pumpForm(WidgetTester tester) async {
    setScreenSize(tester, const Size(500, 1200));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: LoginForm(auth: auth)),
        ),
      ),
    );
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pump();
  }

  testWidgets('shows the sign-in form', (tester) async {
    await pumpForm(tester);

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(field('Email'), findsOneWidget);
    expect(field('Password'), findsOneWidget);
    expect(find.text('Continue as guest'), findsOneWidget);
  });

  testWidgets('requires an email and a password', (tester) async {
    await pumpForm(tester);

    await tapText(tester, 'Sign in');

    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
    verifyNever(
      () => auth.signInWithEmailAndPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    );
  });

  testWidgets('rejects an invalid email', (tester) async {
    await pumpForm(tester);
    await tester.enterText(field('Email'), 'not-an-email');
    await tester.enterText(field('Password'), 'secret123');

    await tapText(tester, 'Sign in');

    expect(find.text('Enter a valid email'), findsOneWidget);
  });

  testWidgets('signs in with the trimmed email', (tester) async {
    await pumpForm(tester);
    await tester.enterText(field('Email'), '  me@example.com ');
    await tester.enterText(field('Password'), 'secret123');

    await tapText(tester, 'Sign in');

    verify(
      () => auth.signInWithEmailAndPassword(
        email: 'me@example.com',
        password: 'secret123',
      ),
    ).called(1);
  });

  testWidgets('shows a clear message for wrong credentials', (tester) async {
    when(
      () => auth.signInWithEmailAndPassword(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenThrow(FirebaseAuthException(code: 'invalid-credential'));
    await pumpForm(tester);
    await tester.enterText(field('Email'), 'me@example.com');
    await tester.enterText(field('Password'), 'wrong');

    await tapText(tester, 'Sign in');
    await tester.pump();

    expect(find.text('Email or password is incorrect.'), findsOneWidget);
  });

  group('registration', () {
    testWidgets('asks to confirm a password of at least 8 characters', (
      tester,
    ) async {
      await pumpForm(tester);
      await tapText(tester, 'Create account');

      expect(find.text('Create an account'), findsOneWidget);
      await tester.enterText(field('Email'), 'me@example.com');
      await tester.enterText(field('Password'), 'short');
      await tester.enterText(field('Confirm password'), 'other');
      await tapText(tester, 'Register');

      expect(find.text('Use at least 8 characters'), findsOneWidget);
      expect(find.text('Passwords do not match'), findsOneWidget);
    });

    testWidgets('creates the account when the form is valid', (tester) async {
      await pumpForm(tester);
      await tapText(tester, 'Create account');
      await tester.enterText(field('Email'), 'me@example.com');
      await tester.enterText(field('Password'), 'longenough');
      await tester.enterText(field('Confirm password'), 'longenough');

      await tapText(tester, 'Register');

      verify(
        () => auth.createUserWithEmailAndPassword(
          email: 'me@example.com',
          password: 'longenough',
        ),
      ).called(1);
    });
  });

  testWidgets('sends a reset link and returns to sign in', (tester) async {
    await pumpForm(tester);
    await tapText(tester, 'Forgot password?');

    expect(find.text('Reset your password'), findsOneWidget);
    expect(field('Password'), findsNothing);
    await tester.enterText(field('Email'), 'me@example.com');
    await tapText(tester, 'Send reset link');
    await tester.pump();

    verify(
      () => auth.sendPasswordResetEmail(email: 'me@example.com'),
    ).called(1);
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(
      find.text('If an account uses this email, a reset link is on its way.'),
      findsOneWidget,
    );
  });

  testWidgets('continues as a guest', (tester) async {
    await pumpForm(tester);

    await tapText(tester, 'Continue as guest');

    verify(() => auth.signInAnonymously()).called(1);
  });
}
