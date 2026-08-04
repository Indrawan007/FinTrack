import 'package:fintrack/app.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/services/budget_notifier_service.dart';
import 'domain/usecases/manage_budget.dart';

/// Entry point aplikasi FinTrack.
///
/// Urutan inisialisasi:
/// 1. Flutter binding
/// 2. Locale data (untuk format tanggal Bahasa Indonesia)
/// 3. System UI configuration
/// 4. Screen orientation
/// 5. Dependency Injection
/// 6. Notifikasi
/// 7. Run app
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

  // Notifikasi
  await NotificationService().initialize();
  await NotificationService().requestPermission();

  await sl<BudgetNotifierService>().initialize(
    manageBudget: sl<ManageBudget>(),
    notificationService: NotificationService(),
  );

  FlutterNativeSplash.remove();

  runApp(const FinTrackApp());
}
