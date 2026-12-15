import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Holds the light/dark/system choice and saves it, so it is restored on the
/// next launch.
class ThemeController extends ChangeNotifier {
  ThemeController(this._prefs)
    : _mode = ThemeMode.values.firstWhere(
        (mode) => mode.name == _prefs.getString(_key),
        orElse: () => ThemeMode.system,
      );

  final SharedPreferences _prefs;
  static const _key = 'theme_mode';
  ThemeMode _mode;

  ThemeMode get mode => _mode;

  Future<void> setMode(ThemeMode mode) async {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
    await _prefs.setString(_key, mode.name);
  }
}
