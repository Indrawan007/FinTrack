import 'package:fintrack/core/constants/app_colors.dart';
import 'package:flutter/material.dart';

/// Helper class untuk menampilkan SnackBar yang konsisten.
///
/// Tiga jenis snackbar:
/// - [success]: Hijau, untuk operasi berhasil
/// - [error]  : Merah, untuk operasi gagal
/// - [info]   : Biru, untuk informasi umum
///
/// Penggunaan:
/// ```dart
/// AppSnackbar.success(context, 'Transaksi berhasil disimpan');
/// AppSnackbar.error(context, 'Gagal menyimpan transaksi');
/// AppSnackbar.info(context, 'Data sedang dimuat...');
/// ```
abstract class AppSnackbar {
  /// Tampilkan snackbar sukses (hijau).
  static void success(BuildContext context, String message) {
    _show(
      context,
      message: message,
      backgroundColor: AppColors.income,
      icon: Icons.check_circle_rounded,
    );
  }

  /// Tampilkan snackbar error (merah).
  static void error(BuildContext context, String message) {
    _show(
      context,
      message: message,
      backgroundColor: AppColors.expense,
      icon: Icons.error_rounded,
    );
  }

  /// Tampilkan snackbar info (biru).
  static void info(BuildContext context, String message) {
    _show(
      context,
      message: message,
      backgroundColor: AppColors.primary,
      icon: Icons.info_rounded,
    );
  }

  /// Tampilkan snackbar warning (kuning).
  static void warning(BuildContext context, String message) {
    _show(
      context,
      message: message,
      backgroundColor: AppColors.warning,
      icon: Icons.warning_rounded,
    );
  }

  static void _show(
    BuildContext context, {
    required String message,
    required Color backgroundColor,
    required IconData icon,
    Duration duration = const Duration(seconds: 3),
  }) {
    // Tutup snackbar sebelumnya jika ada
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: backgroundColor,
        behavior: SnackBarBehavior.floating,
        duration: duration,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
        margin: const EdgeInsets.all(12),
      ),
    );
  }
}
