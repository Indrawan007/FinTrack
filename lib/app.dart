import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/presentation/pages/home/home_page.dart';
import 'package:flutter/material.dart';

/// Root widget aplikasi FinTrack.
///
/// Mengkonfigurasi:
/// - MaterialApp dengan tema kustom
/// - Lokalisasi Bahasa Indonesia
/// - Halaman utama
class FinTrackApp extends StatelessWidget {
  const FinTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppStrings.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,

      // Lokalisasi untuk DatePicker dan format
      localizationsDelegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],

      home: const HomePage(),
    );
  }
}
