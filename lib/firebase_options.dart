// Firebase settings for Quiz Arena.
//
// Option A (recommended): run `flutterfire configure` in the project folder.
// It overwrites this file with your project's real settings.
//
// Option B: pass the values at build time, for example
//   flutter run --dart-define=FIREBASE_API_KEY=... \
//     --dart-define=FIREBASE_APP_ID=... \
//     --dart-define=FIREBASE_SENDER_ID=... \
//     --dart-define=FIREBASE_PROJECT_ID=...
//
// When no settings are given the app still runs: sign-in is replaced by
// offline guest mode and leaderboards, challenges and sharing are disabled.
import 'package:firebase_core/firebase_core.dart';

class DefaultFirebaseOptions {
  static const _apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const _senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const _projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');

  /// Null when Firebase has not been configured for this build.
  static FirebaseOptions? get currentPlatform {
    if (_apiKey.isEmpty || _appId.isEmpty || _projectId.isEmpty) return null;
    return const FirebaseOptions(
      apiKey: _apiKey,
      appId: _appId,
      messagingSenderId: _senderId,
      projectId: _projectId,
      storageBucket: '$_projectId.appspot.com',
    );
  }
}
