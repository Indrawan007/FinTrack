import 'package:shared_preferences/shared_preferences.dart';

/// Service untuk menyimpan preferensi user secara persisten.
///
/// Saat ini hanya menyimpan mode tema (system/light/dark).
class PreferenceService {
  static const String _themeKey = 'theme_mode';

  final SharedPreferences _prefs;

  PreferenceService(this._prefs);

  // ===== THEME MODE =====

  /// Menyimpan index ThemeMode.
  ///
  /// 0 = system, 1 = light, 2 = dark
  Future<void> saveThemeMode(int themeModeIndex) async {
    await _prefs.setInt(_themeKey, themeModeIndex);
  }

  /// Membaca ThemeMode yang tersimpan.
  ///
  /// Default: 0 (system)
  int getThemeMode() {
    return _prefs.getInt(_themeKey) ?? 0;
  }
}
