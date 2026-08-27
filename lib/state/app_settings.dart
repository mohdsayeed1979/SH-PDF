import 'package:flutter/material.dart';

import '../services/preferences/preferences_service.dart';

/// App-wide appearance + language settings, persisted locally (spec §29, §48).
class AppSettings extends ChangeNotifier {
  AppSettings(this._prefs)
    : _themeMode = _parseThemeMode(_prefs.getThemeMode()),
      _locale = _parseLocale(_prefs.getLocale());

  final PreferencesService _prefs;

  ThemeMode _themeMode;
  Locale? _locale;

  ThemeMode get themeMode => _themeMode;

  /// `null` => follow the device locale.
  Locale? get locale => _locale;

  static const supportedLocales = [Locale('en'), Locale('ar')];

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _prefs.setThemeMode(mode.name);
  }

  Future<void> setLocale(Locale? locale) async {
    _locale = locale;
    notifyListeners();
    await _prefs.setLocale(locale?.languageCode ?? '');
  }

  bool get isRtl => _locale?.languageCode == 'ar';

  static ThemeMode _parseThemeMode(String raw) => switch (raw) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };

  static Locale? _parseLocale(String raw) => raw.isEmpty ? null : Locale(raw);
}
