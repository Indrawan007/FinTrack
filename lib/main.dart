import 'dart:async';

import 'package:fintrack/app.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/services/budget_notifier_service.dart';
import 'domain/usecases/manage_budget.dart';

/// Entry point aplikasi FinTrack.
///
/// Urutan inisialisasi (blocking — harus selesai sebelum UI tampil):
/// 1. Flutter binding + native splash
/// 2. Locale data (untuk format tanggal Bahasa Indonesia)
/// 3. System UI configuration
/// 4. Screen orientation
/// 5. Dependency Injection
///
/// Setelah `runApp`, notifikasi disiapkan secara **non-blocking** (lihat
/// [_initializeNotifications]) supaya cold start tidak menunggu dialog
/// izin notifikasi.
void main() async {
  final binding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: binding);

  // ✅ FIX: Inisialisasi locale data untuk format tanggal Indonesia
  //
  // Diperlukan untuk menggunakan DateFormat dengan locale 'id_ID'
  // seperti: DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date)
  await initializeDateFormatting('id_ID', null);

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

  // Dependency Injection
  await initDependencies();

  // UI tampil lebih dulu…
  runApp(const FinTrackApp());
  FlutterNativeSplash.remove();

  // …notifikasi disiapkan di belakang layar.
  unawaited(_initializeNotifications());
}

/// Inisialisasi notifikasi + pemantau anggaran.
///
/// Sengaja tidak di-await di [main]: `requestPermission()` bisa memunculkan
/// dialog sistem dan menahan tampilnya halaman pertama.
Future<void> _initializeNotifications() async {
  try {
    final notificationService = NotificationService();
    await notificationService.initialize();
    await notificationService.requestPermission();

    await sl<BudgetNotifierService>().initialize(
      manageBudget: sl<ManageBudget>(),
      notificationService: notificationService,
    );
  } catch (e, stackTrace) {
    // Notifikasi bersifat opsional: app tetap bisa dipakai tanpa izin.
    AppLogger.error(
      'Inisialisasi notifikasi gagal',
      error: e,
      stackTrace: stackTrace,
      name: 'main',
    );
  }
}
