import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/presentation/pages/home/home_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
// ✅ Import flutter_localizations
import 'package:flutter_localizations/flutter_localizations.dart';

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

            // ✅ FIX: Localizations Delegates
            //
            // GlobalMaterialLocalizations   → Material widgets (DatePicker, dll)
            // GlobalWidgetsLocalizations    → Direction (LTR/RTL)
            // GlobalCupertinoLocalizations  → Cupertino widgets
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],

            // ✅ FIX: Supported Locales
            //
            // Locale pertama = default locale untuk aplikasi
            supportedLocales: const [
              Locale('id', 'ID'), // Bahasa Indonesia
              Locale('en', 'US'), // English (fallback)
            ],

            // ✅ Set locale default ke Indonesia
            locale: const Locale('id', 'ID'),

            home: const HomePage(),
          );
        },
      ),
    );
  }
}
