import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/presentation/pages/home/home_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'presentation/theme/theme_cubit.dart';

/// Root widget aplikasi FinTrack.
class FinTrackApp extends StatelessWidget {
  const FinTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ThemeCubit>.value(
      value: sl<ThemeCubit>(),
      child: BlocBuilder<ThemeCubit, ThemeState>(
        builder: (context, themeState) {
          return MaterialApp(
            title: AppStrings.appName,
            debugShowCheckedModeBanner: false,

            // ── Theme ──
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeState.themeMode,

            // Delegasi lokalisasi Material/Cupertino.
            //
            // Sejak Material pindah ke `package:material_ui`, delegasi Material,
            // Cupertino, dan Widgets datang dari satu daftar: `.delegates`.
            // (`package:flutter_localizations` tidak lagi diimpor di sini karena
            // masih mengekspor kelas dengan nama sama → ambiguous_import.)
            localizationsDelegates: GlobalMaterialLocalizations.delegates,

            // Bahasa yang didukung aplikasi.
            //
            // Locale pertama = default locale untuk aplikasi
            supportedLocales: const [
              Locale('id', 'ID'), // Bahasa Indonesia
              Locale('en', 'US'), // English (fallback)
            ],

            // ✅ Set locale default ke Indonesia
            locale: const Locale('id', 'ID'),

            // Status bar mengikuti tema: di dark mode ikon harus terang,
            // di light mode gelap. Sebelumnya brightness dipaku ke `dark`
            // sehingga ikon tidak terbaca di dark mode.
            builder: (context, child) {
              final isDark = Theme.of(context).brightness == Brightness.dark;

              // Jembatan kompatibilitas untuk dependency yang masih memakai
              // `package:flutter/material.dart` (fl_chart, flutter_slidable,
              // google_fonts). Tanpa ini widget mereka tidak menemukan Theme,
              // MaterialLocalizations, atau ancestor `Material`. Bisa dilepas
              // begitu semua dependency ikut pindah ke `material_ui`.
              // ignore: deprecated_member_use
              final bridged = MaterialUiCompatibilityBridge(
                child: child ?? const SizedBox.shrink(),
              );

              return AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle(
                  statusBarColor: Colors.transparent,
                  statusBarIconBrightness:
                      isDark ? Brightness.light : Brightness.dark,
                  // iOS memakai brightness latar belakang, bukan ikon.
                  statusBarBrightness:
                      isDark ? Brightness.dark : Brightness.light,
                ),
                child: bridged,
              );
            },

            home: const HomePage(),
          );
        },
      ),
    );
  }
}
