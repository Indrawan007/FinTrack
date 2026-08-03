import 'package:fintrack/app.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Entry point aplikasi FinTrack.
///
/// Menjalankan inisialisasi yang diperlukan sebelum
/// memulai render UI:
/// 1. Flutter binding
/// 2. System UI configuration
/// 3. Dependency injection
/// 4. Default data seeding
void main() async {
  // Pastikan Flutter framework sudah terinisialisasi
  WidgetsFlutterBinding.ensureInitialized();

  // Konfigurasi system UI (status bar)
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // Orientasi portrait only
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Inisialisasi dependency injection & default data
  await initDependencies();

  // Jalankan aplikasi
  runApp(const FinTrackApp());
}
