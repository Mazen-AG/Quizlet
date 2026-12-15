import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'home_screen.dart';
import 'LoginScreen.dart';
import 'player_store.dart';
import 'quiz_database.dart';
import 'score_sync_controller.dart';

class _LocalDataUnavailable implements Exception {
  const _LocalDataUnavailable();
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late Stream<User?> _session = _watchSession();

  Stream<User?> _watchSession() async* {
    try {
      await QuizDatabase.open();
    } catch (_) {
      throw const _LocalDataUnavailable();
    }
    await Firebase.initializeApp();
    await for (final user in FirebaseAuth.instance.userChanges()) {
      if (user != null) {
        try {
          await PlayerStore().save(
            LocalPlayer(
              uid: user.uid,
              isGuest: user.isAnonymous,
              displayName: user.displayName,
              email: user.email,
            ),
          );
        } catch (error) {
          debugPrint('Could not save the local player profile: $error');
        }
      }
      if (!mounted) return;
      context.read<ScoreSyncController>().setOwner(
        user == null || user.isAnonymous ? null : user.uid,
      );
      yield user;
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _session,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 12,
                children: [
                  Text(
                    snapshot.error is _LocalDataUnavailable
                        ? 'Could not open saved data.'
                        : 'Could not connect to Firebase.',
                  ),
                  TextButton(
                    onPressed: () => setState(() => _session = _watchSession()),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.data == null ? const Loginscreen() : const HomeScreen();
      },
    );
  }
}
