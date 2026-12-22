import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';

/// Logger terpusat untuk aplikasi.
///
/// Kenapa tidak pakai `print`?
/// - `print` tetap jalan di build release dan bisa membocorkan data
///   (nominal transaksi, path file backup) ke logcat.
/// - `debugPrint`/`log` bisa dibungkus level & nama channel, sehingga
///   mudah difilter saat debugging.
///
/// Semua pemanggilan [debug] otomatis no-op di release mode,
/// sementara [error] tetap dicatat (level 1000) supaya crash/migrasi
/// yang gagal tidak hilang tanpa jejak.
abstract class AppLogger {
  static const String _defaultName = 'FinTrack';

  /// Log untuk kebutuhan debugging. Tidak dieksekusi di release mode.
  static void debug(String message, {String name = _defaultName}) {
    if (kDebugMode) {
      developer.log(message, name: name);
    }
  }

  /// Log error. Tetap dieksekusi di release mode.
  static void error(
    String message, {
    Object? error,
    StackTrace? stackTrace,
    String name = _defaultName,
  }) {
    developer.log(
      message,
      name: name,
      error: error,
      stackTrace: stackTrace,
      level: 1000,
    );
  }
}
