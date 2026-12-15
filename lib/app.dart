import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app_services.dart';
import 'core/sync/sync_service.dart';
import 'core/theme/theme_controller.dart';
import 'viewmodels/session_view_model.dart';
import 'views/routes.dart';

/// Root widget: provides the services and app-wide view-models, applies the
/// saved theme, and locks the database whenever the app goes inactive.
class QuizArenaApp extends StatefulWidget {
  const QuizArenaApp({
    super.key,
    required this.services,
    required this.lightTheme,
    required this.darkTheme,
  });

  final AppServices services;
  final ThemeData lightTheme;
  final ThemeData darkTheme;

  @override
  State<QuizArenaApp> createState() => _QuizArenaAppState();
}

class _QuizArenaAppState extends State<QuizArenaApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(widget.services.sync.flush());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        // Close the encrypted database so its key is not kept in memory
        // while the app is in the background.
        unawaited(widget.services.database.lock());
      case AppLifecycleState.resumed:
        // Coming back is a good moment to upload anything still queued.
        unawaited(widget.services.sync.flush());
      case AppLifecycleState.inactive:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = widget.services;
    return MultiProvider(
      providers: [
        Provider<AppServices>.value(value: services),
        ChangeNotifierProvider<ThemeController>.value(value: services.theme),
        ChangeNotifierProvider<SyncService>.value(value: services.sync),
        ChangeNotifierProvider(create: (_) => SessionViewModel(services.auth)),
      ],
      child: Consumer<ThemeController>(
        builder: (context, theme, _) => MaterialApp(
          title: 'Quiz Arena',
          debugShowCheckedModeBanner: false,
          theme: widget.lightTheme,
          darkTheme: widget.darkTheme,
          themeMode: theme.mode,
          initialRoute: AppRoutes.splash,
          onGenerateRoute: AppRoutes.onGenerateRoute,
        ),
      ),
    );
  }
}
