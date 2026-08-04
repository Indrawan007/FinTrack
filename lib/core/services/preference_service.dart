import 'package:shared_preferences/shared_preferences.dart';

/// Service untuk menyimpan preferensi user secara persisten.
///
/// Menggunakan [SharedPreferences] untuk menyimpan:
/// - Mode tema (light/dark/system)
/// - Preferensi lainnya di masa depan
class PreferenceService {
  static const String _themeKey = 'theme_mode';
  static const String _firstLaunchKey = 'first_launch';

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

  // ===== FIRST LAUNCH =====

  /// Mengecek apakah ini pertama kali aplikasi dibuka.
  bool isFirstLaunch() {
    return _prefs.getBool(_firstLaunchKey) ?? true;
  }

  /// Menandai bahwa aplikasi sudah pernah dibuka.
  Future<void> markLaunched() async {
    await _prefs.setBool(_firstLaunchKey, false);
  }
}
