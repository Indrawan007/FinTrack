import 'package:fintrack/app.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Entry point aplikasi FinTrack.
///
/// Urutan inisialisasi:
/// 1. Flutter binding
/// 2. System UI
/// 3. Orientasi
/// 4. Dependency Injection
/// 5. Notifikasi
/// 6. Default data seeding
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // System UI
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

  // Dependency Injection
  await initDependencies();

  // Notifikasi
  await NotificationService().initialize();
  await NotificationService().requestPermission();

  runApp(const FinTrackApp());
}
