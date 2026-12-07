import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Manages the active application [Locale] (`id` or `en`) and persists it in
/// [SharedPreferences].
class LocaleProvider extends ChangeNotifier {
  LocaleProvider({this._prefs});

  static const String storageKey = 'app_locale';
  static const List<Locale> supportedLocales = [Locale('id'), Locale('en')];

  final SharedPreferences? _prefs;
  Locale _locale = const Locale('id');

  Locale get locale => _locale;

  /// Loads the saved language code from [SharedPreferences].
  Future<void> load() async {
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    final savedCode = prefs.getString(storageKey);
    if (savedCode == 'en' || savedCode == 'id') {
      _locale = Locale(savedCode!);
      notifyListeners();
    }
  }

  /// Updates the active [Locale] and persists it locally.
  Future<void> setLocale(Locale newLocale) async {
    if (newLocale.languageCode != 'id' && newLocale.languageCode != 'en') {
      return;
    }
    if (_locale.languageCode == newLocale.languageCode) return;
    _locale = Locale(newLocale.languageCode);
    notifyListeners();
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    await prefs.setString(storageKey, _locale.languageCode);
  }
}
