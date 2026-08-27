import 'package:shared_preferences/shared_preferences.dart';

/// Typed wrapper around [SharedPreferences] for all local, non-sensitive
/// settings. Never used for passwords or document contents.
class PreferencesService {
  PreferencesService(this._prefs);

  final SharedPreferences _prefs;

  static Future<PreferencesService> create() async =>
      PreferencesService(await SharedPreferences.getInstance());

  // Keys
  static const _kThemeMode = 'settings.themeMode'; // system|light|dark
  static const _kLocale = 'settings.locale'; // '', 'en', 'ar'
  static const _kFavorites = 'tools.favorites';
  static const _kRecent = 'files.recent';
  static const _kCv = 'cv.data';
  static const _kGuest = 'auth.guest';
  static const _kOnboarded = 'app.onboarded';
  static const _kLastUpdatePrompt = 'update.lastPromptVersion';

  String getThemeMode() => _prefs.getString(_kThemeMode) ?? 'system';
  Future<void> setThemeMode(String value) =>
      _prefs.setString(_kThemeMode, value);

  String getLocale() => _prefs.getString(_kLocale) ?? '';
  Future<void> setLocale(String value) => _prefs.setString(_kLocale, value);

  List<String> getFavorites() => _prefs.getStringList(_kFavorites) ?? const [];
  Future<void> setFavorites(List<String> ids) =>
      _prefs.setStringList(_kFavorites, ids);

  String? getRecentJson() => _prefs.getString(_kRecent);
  Future<void> setRecentJson(String json) => _prefs.setString(_kRecent, json);

  String? getCvJson() => _prefs.getString(_kCv);
  Future<void> setCvJson(String json) => _prefs.setString(_kCv, json);
  Future<void> clearCv() => _prefs.remove(_kCv);

  bool isGuest() => _prefs.getBool(_kGuest) ?? false;
  Future<void> setGuest(bool value) => _prefs.setBool(_kGuest, value);

  bool isOnboarded() => _prefs.getBool(_kOnboarded) ?? false;
  Future<void> setOnboarded(bool value) => _prefs.setBool(_kOnboarded, value);

  String? getLastUpdatePromptVersion() => _prefs.getString(_kLastUpdatePrompt);
  Future<void> setLastUpdatePromptVersion(String v) =>
      _prefs.setString(_kLastUpdatePrompt, v);

  Future<void> clearHistory() => _prefs.remove(_kRecent);
}
