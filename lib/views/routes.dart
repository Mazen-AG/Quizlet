import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app_services.dart';
import '../data/models/models.dart';
import '../viewmodels/challenge_view_model.dart';
import '../viewmodels/game_setup_view_model.dart';
import '../viewmodels/game_view_model.dart';
import '../viewmodels/home_view_model.dart';
import '../viewmodels/packs_view_model.dart';
import '../viewmodels/profile_view_model.dart';
import '../viewmodels/results_view_model.dart';
import '../viewmodels/session_view_model.dart';
import 'auth/forgot_password_screen.dart';
import 'auth/login_screen.dart';
import 'auth/register_screen.dart';
import 'auth/splash_screen.dart';
import 'challenge/challenge_screen.dart';
import 'game/game_setup_screen.dart';
import 'game/question_screen.dart';
import 'game/results_screen.dart';
import 'home/home_screen.dart';
import 'packs/pack_editor_screen.dart';
import 'packs/packs_screen.dart';
import 'profile/profile_screen.dart';
import 'settings/settings_screen.dart';

/// Every screen and how it is reached. Each route creates the view-model
/// its screen needs, so a screen only talks to its view-model.
class AppRoutes {
  static const splash = '/';
  static const login = '/login';
  static const register = '/register';
  static const forgotPassword = '/forgot-password';
  static const home = '/home';
  static const gameSetup = '/game-setup'; // argument: bool passAndPlay
  static const game = '/game'; // argument: GameSettings
  static const results = '/results'; // argument: String matchId
  static const profile = '/profile'; // argument: int initial tab
  static const settings = '/settings';
  static const packs = '/packs';
  static const packEditor = '/packs/edit'; // argument: QuestionPack?
  static const challenge = '/challenge';

  static Route<dynamic> onGenerateRoute(RouteSettings route) {
    Widget page(BuildContext context) {
      final services = context.read<AppServices>();
      final player = context.read<SessionViewModel>().player;

      switch (route.name) {
        case splash:
          return const SplashScreen();
        case login:
          return const LoginScreen();
        case register:
          return const RegisterScreen();
        case forgotPassword:
          return const ForgotPasswordScreen();
      }

      // Every other screen needs a player.
      if (player == null) return const LoginScreen();

      switch (route.name) {
        case home:
          return ChangeNotifierProvider(
            create: (_) => HomeViewModel(services.matches)..load(player),
            child: const HomeScreen(),
          );
        case gameSetup:
          return ChangeNotifierProvider(
            create: (_) => GameSetupViewModel(
              services.trivia,
              passAndPlay: route.arguments == true,
            )..loadCategories(),
            child: const GameSetupScreen(),
          );
        case game:
          final settings = route.arguments as GameSettings;
          return ChangeNotifierProvider(
            create: (_) => GameViewModel(
              settings: settings,
              player: player,
              trivia: services.trivia,
              matches: services.matches,
              onMatchSaved: services.sync.flush,
            )..start(),
            child: const QuestionScreen(),
          );
        case results:
          return ChangeNotifierProvider(
            create: (_) =>
                ResultsViewModel(services.matches, route.arguments as String)
                  ..load(),
            child: const ResultsScreen(),
          );
        case profile:
          return ChangeNotifierProvider(
            create: (_) => ProfileViewModel(
              matches: services.matches,
              leaderboards: services.leaderboards,
              challenges: services.challenges,
              player: player,
            )..loadAll(),
            child: ProfileScreen(initialTab: route.arguments as int? ?? 0),
          );
        case settings:
          return const SettingsScreen();
        case packs:
          return ChangeNotifierProvider(
            create: (_) =>
                PacksViewModel(services.packs, onQueued: services.sync.flush)
                  ..load(),
            child: const PacksScreen(),
          );
        case packEditor:
          return ChangeNotifierProvider(
            create: (_) => PackEditorViewModel(
              packs: services.packs,
              owner: player,
              existing: route.arguments as QuestionPack?,
            ),
            child: const PackEditorScreen(),
          );
        case challenge:
          return ChangeNotifierProvider(
            create: (_) => ChallengeViewModel(
              trivia: services.trivia,
              challenges: services.challenges,
              matches: services.matches,
              player: player,
            ),
            child: const ChallengeScreen(),
          );
      }
      return const HomeScreen();
    }

    if (route.name == splash) {
      return PageRouteBuilder<void>(
        settings: route,
        pageBuilder: (context, _, _) => page(context),
      );
    }
    return MaterialPageRoute<void>(settings: route, builder: page);
  }
}
