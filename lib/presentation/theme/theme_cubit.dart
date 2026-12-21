import 'package:fintrack/core/services/preference_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// State untuk ThemeCubit - hanya menyimpan ThemeMode.
class ThemeState {
  final ThemeMode themeMode;

  const ThemeState(this.themeMode);
}

/// Cubit untuk mengelola tema aplikasi (light/dark/system).
///
/// Perubahan tema disimpan ke [PreferenceService] sehingga
/// tetap tersimpan setelah aplikasi ditutup.
///
/// Penggunaan:
/// ```dart
/// context.read<ThemeCubit>().setThemeMode(ThemeMode.dark);
/// ```
class ThemeCubit extends Cubit<ThemeState> {
  final PreferenceService _preferenceService;

  ThemeCubit(this._preferenceService)
      : super(ThemeState(
          _indexToThemeMode(_preferenceService.getThemeMode()),
        ));

  /// Mengubah tema dan menyimpan pilihan.
  Future<void> setThemeMode(ThemeMode mode) async {
    await _preferenceService.saveThemeMode(_themeModeToIndex(mode));
    emit(ThemeState(mode));
  }

  /// Konversi index ke ThemeMode.
  static ThemeMode _indexToThemeMode(int index) {
    switch (index) {
      case 1:
        return ThemeMode.light;
      case 2:
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  /// Konversi ThemeMode ke index untuk storage.
  int _themeModeToIndex(ThemeMode mode) {
    switch (mode) {
      case ThemeMode.light:
        return 1;
      case ThemeMode.dark:
        return 2;
      default:
        return 0;
    }
  }
}
