import 'package:fintrack/app.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Entry point aplikasi FinTrack.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // System UI
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // Portrait only
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Dependency Injection & seed data
  await initDependencies();

  // ✅ Inisialisasi notifikasi
  await NotificationService().initialize();
  await NotificationService().requestPermission();

  runApp(const FinTrackApp());
}
