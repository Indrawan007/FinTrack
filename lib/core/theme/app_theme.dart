import 'package:fintrack/core/constants/app_colors.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Konfigurasi tema lengkap aplikasi FinTrack.
///
/// Mendukung dua mode:
/// - [lightTheme]: Tema terang (default)
/// - [darkTheme]: Tema gelap
///
/// Penggunaan:
/// ```dart
/// MaterialApp(
///   theme: AppTheme.lightTheme,
///   darkTheme: AppTheme.darkTheme,
///   themeMode: ThemeMode.system,
/// )
/// ```
abstract class AppTheme {
  // ============================================================
  // LIGHT THEME
  // ============================================================

  static ThemeData get lightTheme => _buildTheme(
        brightness: Brightness.light,
        background: AppColors.lightBackground,
        surface: AppColors.lightSurface,
        textPrimary: AppColors.lightTextPrimary,
        textSecondary: AppColors.lightTextSecondary,
        border: AppColors.lightBorder,
        divider: AppColors.lightDivider,
        cardBg: AppColors.lightCardBg,
        inputFill: AppColors.lightBackground,
        appBarBg: AppColors.lightSurface,
        navBarBg: AppColors.lightSurface,
      );

  // ============================================================
  // DARK THEME
  // ============================================================

  static ThemeData get darkTheme => _buildTheme(
        brightness: Brightness.dark,
        background: AppColors.darkBackground,
        surface: AppColors.darkSurface,
        textPrimary: AppColors.darkTextPrimary,
        textSecondary: AppColors.darkTextSecondary,
        border: AppColors.darkBorder,
        divider: AppColors.darkDivider,
        cardBg: AppColors.darkCardBg,
        inputFill: AppColors.darkSurface,
        appBarBg: AppColors.darkSurface,
        navBarBg: AppColors.darkSurface,
      );

  // ============================================================
  // THEME BUILDER (shared logic)
  // ============================================================

  /// Gaya teks keluarga Inter. Font dibundel di `assets/fonts/` (lihat
  /// `pubspec.yaml`), jadi tidak ada pengambilan font dari jaringan.
  static TextStyle _inter({
    double? fontSize,
    FontWeight? fontWeight,
    Color? color,
  }) {
    return TextStyle(
      fontFamily: 'Inter',
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );
  }

  static ThemeData _buildTheme({
    required Brightness brightness,
    required Color background,
    required Color surface,
    required Color textPrimary,
    required Color textSecondary,
    required Color border,
    required Color divider,
    required Color cardBg,
    required Color inputFill,
    required Color appBarBg,
    required Color navBarBg,
  }) {
    return ThemeData(
        useMaterial3: true,
        brightness: brightness,

        // === Color Scheme ===
        colorScheme: ColorScheme(
          brightness: brightness,
          primary: AppColors.primary,
          onPrimary: Colors.white,
          secondary: AppColors.primaryLight,
          onSecondary: Colors.white,
          error: AppColors.expense,
          onError: Colors.white,
          surface: surface,
          onSurface: textPrimary,
        ),

        // === Scaffold ===
        scaffoldBackgroundColor: background,

        // === Typography ===
        // `fontFamily` membuat seluruh gaya teks bawaan memakai Inter;
        // `textTheme` di bawah hanya menimpa ukuran/bobot yang dipakai app.
        fontFamily: 'Inter',
        textTheme: TextTheme(
          headlineLarge: _inter(
          headlineLarge: _inter(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
          headlineMedium: _inter(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          titleLarge: _inter(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          titleMedium: _inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          bodyLarge: _inter(
            fontSize: 16,
            fontWeight: FontWeight.w400,
            color: textPrimary,
          ),
          bodyMedium: _inter(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: textSecondary,
          ),
          labelLarge: _inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),

        // === AppBar ===
        appBarTheme: AppBarTheme(
          elevation: 0,
          centerTitle: true,
          backgroundColor: appBarBg,
          foregroundColor: textPrimary,
          surfaceTintColor: Colors.transparent,
          // Ikon status bar harus kontras dengan AppBar (dulu dipaku gelap
          // sehingga tak terbaca di dark mode).
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: brightness == Brightness.dark
                ? Brightness.light
                : Brightness.dark,
            statusBarBrightness: brightness, // iOS
          ),
          titleTextStyle: _inter(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
        ),

        // === Card ===
        cardTheme: CardThemeData(
          elevation: 0,
          color: cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: border, width: 1),
          ),
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        ),

        // === Input ===
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: inputFill,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 2),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.expense),
          ),
          hintStyle: _inter(
            color: textSecondary,
            fontSize: 14,
          ),
          labelStyle: _inter(
            color: textSecondary,
            fontSize: 14,
          ),
        ),

        // === Elevated Button ===
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: _inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),

        // === Bottom Navigation ===
        bottomNavigationBarTheme: BottomNavigationBarThemeData(
          backgroundColor: navBarBg,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: textSecondary,
          type: BottomNavigationBarType.fixed,
          elevation: 8,
        ),

        // === FAB ===
        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 4,
          shape: CircleBorder(),
        ),

        // === Divider ===
        dividerTheme: DividerThemeData(
          color: divider,
          thickness: 1,
          space: 0,
        ),

        // === Dialog ===
        dialogTheme: DialogThemeData(
          backgroundColor: surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),

        // === Switch ===
        switchTheme: SwitchThemeData(
          thumbColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.primary;
            }
            return textSecondary;
          }),
          trackColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return AppColors.primary.withValues(alpha: 0.3);
            }
            return border;
          }),
        ),

        // === Data Picker ===
        datePickerTheme: DatePickerThemeData(
          backgroundColor: surface,
          headerBackgroundColor: AppColors.primary,
          headerForegroundColor: Colors.white,
          todayBackgroundColor: WidgetStateProperty.all(
            AppColors.primary.withValues(alpha: 0.15),
          ),
          todayForegroundColor: WidgetStateProperty.all(AppColors.primary),
          dayStyle: const TextStyle(fontSize: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
        ));
  }
}
