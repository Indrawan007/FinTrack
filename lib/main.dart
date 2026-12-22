import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:fintrack/app.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'core/services/budget_notifier_service.dart';
import 'domain/usecases/manage_budget.dart';
import 'presentation/navigation/tab_navigation_controller.dart';

/// Entry point aplikasi FinTrack.
///
/// Urutan inisialisasi (blocking — harus selesai sebelum UI tampil):
/// 0. Penangkap error global (`_installErrorHandlers`)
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
  _installErrorHandlers();
  FlutterNativeSplash.preserve(widgetsBinding: binding);

  // Inisialisasi locale data untuk format tanggal Bahasa Indonesia.
  //
  // Diperlukan untuk menggunakan DateFormat dengan locale 'id_ID'
  // seperti: DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(date)
  await initializeDateFormatting('id_ID', null);

  // Catatan: style status bar diatur di `FinTrackApp` (mengikuti tema),
  // bukan di sini — dulu dipaku ke ikon gelap dan tidak terbaca di dark mode.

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

  // …kategori bawaan diisi & notifikasi disiapkan di belakang layar.
  unawaited(seedDefaultCategories());
  unawaited(_initializeNotifications());
}

/// Pasang penangkap error global.
///
/// Ada dua jalur error yang tidak tertangkap `try/catch` biasa:
/// - [FlutterError.onError] untuk error di fase build/layout/paint.
/// - [PlatformDispatcher.onError] untuk error asinkron yang lolos dari
///   `Future`/`Timer` (mis. dari plugin atau callback tanpa `await`).
///
/// Keduanya diteruskan ke [AppLogger] supaya tidak hilang tanpa jejak di
/// release, lalu handler bawaan tetap dipanggil agar layar merah/log debug
/// Flutter tidak hilang saat pengembangan.
void _installErrorHandlers() {
  final previousOnError = FlutterError.onError;

  FlutterError.onError = (details) {
    AppLogger.error(
      'FlutterError: ${details.exceptionAsString()}',
      error: details.exception,
      stackTrace: details.stack,
      name: 'FlutterError',
    );
    previousOnError?.call(details);
  };

  PlatformDispatcher.instance.onError = (error, stackTrace) {
    AppLogger.error(
      'Error asinkron tak tertangani',
      error: error,
      stackTrace: stackTrace,
      name: 'PlatformDispatcher',
    );
    // Sudah dicatat di atas; `true` mencegah error yang sama dilaporkan dua
    // kali oleh pelaporan bawaan Flutter.
    return true;
  };
}

/// Inisialisasi notifikasi + pemantau anggaran.
///
/// Sengaja tidak di-await di [main] supaya kanal notifikasi dan pemantau
/// anggaran disiapkan di belakang layar. **Izin notifikasi tidak diminta di
/// sini** — permintaan izin terjadi saat user membuat anggaran pertama
/// (`NotificationService.requestPermissionOnce`).
Future<void> _initializeNotifications() async {
  try {
    final notificationService = NotificationService();
    await notificationService.initialize();

    // Tap notifikasi anggaran membuka tab Anggaran, bukan tab terakhir yang
    // sedang terbuka.
    notificationService.payloads.listen((payload) {
      if (payload == NotificationService.payloadNavigateBudget) {
        sl<TabNavigationController>().select(HomeTab.budget);
      }
    });
    // Izin notifikasi sengaja TIDAK diminta di sini: dialog izin tanpa
    // konteks di awal aplikasi mudah ditolak. Permintaan dilakukan saat
    // user membuat anggaran pertama (NotificationService.requestPermissionOnce).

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
