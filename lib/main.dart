import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:json_theme/json_theme.dart';

import 'app.dart';
import 'app_services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Material 3 light and dark themes, kept as JSON in assets/themes.
  Future<ThemeData> loadTheme(String path) async {
    final json = jsonDecode(await rootBundle.loadString(path));
    return ThemeDecoder.decodeThemeData(json)!;
  }

  final lightTheme = await loadTheme('assets/themes/light_theme.json');
  final darkTheme = await loadTheme('assets/themes/dark_theme.json');
  final services = await AppServices.create();

  runApp(
    QuizArenaApp(
      services: services,
      lightTheme: lightTheme,
      darkTheme: darkTheme,
    ),
  );
}
