import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages the application [ThemeMode] (system, light, or dark) and persists it
/// in [SharedPreferences].
class ThemeProvider extends ChangeNotifier {
  ThemeProvider({this._prefs});

  static const String storageKey = 'app_theme_mode';

  final SharedPreferences? _prefs;
  ThemeMode _themeMode = ThemeMode.system;

  ThemeMode get themeMode => _themeMode;

  /// Loads the saved [ThemeMode] from [SharedPreferences].
  Future<void> load() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final saved = prefs.getString(storageKey);
    _themeMode = _parseThemeMode(saved);
    notifyListeners();
  }

  /// Updates the active [ThemeMode] and persists it locally.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (_themeMode == mode) return;
    _themeMode = mode;
    notifyListeners();
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(storageKey, _serializeThemeMode(mode));
  }

  static ThemeMode _parseThemeMode(String? value) {
    switch (value) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  static String _serializeThemeMode(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 'light';
      case ThemeMode.dark:
        return 'dark';
      case ThemeMode.system:
        return 'system';
    }
  }
}
