import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' hide Category;
import 'package:shared_preferences/shared_preferences.dart';

import 'core/config/env.dart';
import 'core/database/app_database.dart';
import 'core/database/encrypted_opener.dart';
import 'core/network/dio_client.dart';
import 'core/sync/sync_service.dart';
import 'core/theme/theme_controller.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/match_repository.dart';
import 'data/repositories/social_repository.dart';
import 'data/repositories/trivia_repository.dart';
import 'data/sources/local/match_dao.dart';
import 'data/sources/local/pack_dao.dart';
import 'data/sources/local/question_cache_dao.dart';
import 'data/sources/remote/auth_source.dart';
import 'data/sources/remote/cloud_source.dart';
import 'data/sources/remote/trivia_remote_source.dart';
import 'firebase_options.dart';

/// Every long-lived object, created once at start-up and handed to the
/// widget tree through Provider. Views never build these themselves.
class AppServices {
  AppServices({
    required this.env,
    required this.database,
    required this.theme,
    required this.auth,
    required this.trivia,
    required this.matches,
    required this.leaderboards,
    required this.challenges,
    required this.packs,
    required this.sync,
    required this.firebaseReady,
  });

  final Env env;
  final AppDatabase database;
  final ThemeController theme;
  final AuthRepository auth;
  final TriviaRepository trivia;
  final MatchRepository matches;
  final LeaderboardRepository leaderboards;
  final ChallengeRepository challenges;
  final PackRepository packs;
  final SyncService sync;

  /// False when Firebase was not configured; the app then runs offline.
  final bool firebaseReady;

  static Future<AppServices> create() async {
    final env = Env.current;

    // Firebase is optional so the app can still be demoed without it.
    var firebaseReady = false;
    try {
      final options = DefaultFirebaseOptions.currentPlatform;
      if (options != null) {
        await Firebase.initializeApp(options: options);
      } else {
        // Uses android/app/google-services.json when it is present.
        await Firebase.initializeApp();
      }
      firebaseReady = true;
    } catch (error) {
      debugPrint('Firebase not configured, running offline only: $error');
    }

    final AuthSource authSource = firebaseReady
        ? FirebaseAuthSource()
        : UnavailableAuthSource();
    final CloudSource cloud = firebaseReady
        ? FirestoreCloudSource()
        : UnavailableCloudSource();

    final database = AppDatabase(encryptedOpener(DatabaseKeyStore()));
    final matchDao = MatchDao(database);
    final client = DioClient.create(env);

    final sync = SyncService(queue: matchDao, cloud: cloud);

    return AppServices(
      env: env,
      database: database,
      theme: ThemeController(await SharedPreferences.getInstance()),
      auth: AuthRepository(auth: authSource, cloud: cloud, matchDao: matchDao),
      trivia: TriviaRepository(
        remote: TriviaRemoteSource(client.dio),
        cache: QuestionCacheDao(database),
      ),
      matches: MatchRepository(matchDao),
      leaderboards: LeaderboardRepository(cloud),
      challenges: ChallengeRepository(cloud),
      packs: PackRepository(
        dao: PackDao(database),
        queue: matchDao,
        cloud: cloud,
      ),
      sync: sync,
      firebaseReady: firebaseReady,
    );
  }
}
