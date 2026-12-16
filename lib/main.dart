import 'package:flutter/material.dart';
import 'LoadingScreen.dart';
import 'package:json_theme/json_theme.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:provider/provider.dart';

import 'app_settings.dart';
import 'profile_view_model.dart';
import 'quiz_database.dart';
import 'quiz_notifications.dart';
import 'score_sync_controller.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final themeStrL = await rootBundle.loadString(
    'assets/themes/light_theme.json',
  );
  final themeJsonL = jsonDecode(themeStrL);
  final lightTheme = ThemeDecoder.decodeThemeData(themeJsonL)!;
  final themeStrD = await rootBundle.loadString(
    'assets/themes/dark_theme.json',
  );
  final themeJsonD = jsonDecode(themeStrD);
  final darkTheme = ThemeDecoder.decodeThemeData(themeJsonD)!;

  final settings = await AppSettings.load();
  // Lock the encrypted database while the app is in the background.
  QuizDatabase.closeWhenInactive();
  try {
    await QuizNotifications.instance.initialize();
  } catch (error) {
    debugPrint('Could not start notifications: $error');
  }
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider(create: (_) => ProfileViewModel()),
        ChangeNotifierProvider(create: (_) => ScoreSyncController()),
      ],
      child: MyApp(darkTheme: darkTheme, lightTheme: lightTheme),
    ),
  );
}

class MyApp extends StatelessWidget {
  final ThemeData darkTheme;
  final ThemeData lightTheme;
  const MyApp({super.key, required this.darkTheme, required this.lightTheme});

  // The root of the app: both themes, the saved theme choice and the first screen.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Quiz Arena',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: context.select((AppSettings settings) => settings.theme),
      home: const Loadingscreen(),
    );
  }
}

//TODO: use this in the other screens to set the title correctly
/*
import 'package:flutter/services.dart';

void setAppTitle(String title, BuildContext context) {
  SystemChrome.setApplicationSwitcherDescription(
    ApplicationSwitcherDescription(
      label: title,
      primaryColor: Theme.of(context).primaryColor.value,
    ),
  );
}
 */

//TODO: found this near package for simple speach to text for flutter, try it out in milestone 2 https://pub.dev/packages/speech_to_text
