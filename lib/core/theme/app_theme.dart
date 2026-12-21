import 'package:fintrack/core/constants/app_colors.dart';
// `google_fonts` masih berbasis `package:flutter/material.dart`; alias ini
// hanya dipakai untuk memetakan `TextTheme` lamanya (lihat
// `_remapTextTheme`). Bisa dihapus begitu `google_fonts` ikut pindah.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy show TextTheme;
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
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

  /// Petakan `TextTheme` lama (`package:flutter/material.dart`) ke `TextTheme`
  /// `package:material_ui` — field-nya sama, tipenya beda kelas.
  static TextTheme _remapTextTheme(legacy.TextTheme from) {
    return TextTheme(
      displayLarge: from.displayLarge,
      displayMedium: from.displayMedium,
      displaySmall: from.displaySmall,
      headlineLarge: from.headlineLarge,
      headlineMedium: from.headlineMedium,
      headlineSmall: from.headlineSmall,
      titleLarge: from.titleLarge,
      titleMedium: from.titleMedium,
      titleSmall: from.titleSmall,
      bodyLarge: from.bodyLarge,
      bodyMedium: from.bodyMedium,
      bodySmall: from.bodySmall,
      labelLarge: from.labelLarge,
      labelMedium: from.labelMedium,
      labelSmall: from.labelSmall,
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
        // `google_fonts` mengembalikan `TextTheme` milik
        // `package:flutter/material.dart`, sementara `ThemeData` sekarang
        // memakai `TextTheme` dari `package:material_ui`. Keduanya kelas
        // berbeda, jadi dipetakan dulu lewat `_remapTextTheme`.
        textTheme: _remapTextTheme(GoogleFonts.interTextTheme()).copyWith(
          headlineLarge: GoogleFonts.inter(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: textPrimary,
          ),
          headlineMedium: GoogleFonts.inter(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          titleLarge: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          titleMedium: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: textPrimary,
          ),
          bodyLarge: GoogleFonts.inter(
            fontSize: 16,
            fontWeight: FontWeight.w400,
            color: textPrimary,
          ),
          bodyMedium: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: textSecondary,
          ),
          labelLarge: GoogleFonts.inter(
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
          titleTextStyle: GoogleFonts.inter(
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
          hintStyle: GoogleFonts.inter(
            color: textSecondary,
            fontSize: 14,
          ),
          labelStyle: GoogleFonts.inter(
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
            textStyle: GoogleFonts.inter(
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
