import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/backup_service.dart';
import 'package:fintrack/core/services/export_service.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/core/utils/extensions.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:fintrack/presentation/widgets/confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/get_transaction.dart';
import '../../theme/theme_cubit.dart';

/// Halaman pengaturan aplikasi.
///
/// Fitur yang tersedia:
/// - 🌙 Toggle Dark Mode
/// - 📄 Export ke PDF
/// - 📊 Export ke Excel
/// - 💾 Backup Database
/// - 📂 Restore Database
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // === Section: Tampilan ===
          const _SectionHeader(title: 'Tampilan'),
          const SizedBox(height: 8),
          _ThemeToggleCard(),
          const SizedBox(height: 24),

          // === Section: Ekspor Laporan ===
          const _SectionHeader(title: 'Ekspor Laporan'),
          const SizedBox(height: 8),
          _SettingCard(
            icon: Icons.picture_as_pdf_rounded,
            iconColor: AppColors.expense,
            title: 'Export ke PDF',
            subtitle: 'Laporan keuangan bulan ini dalam format PDF',
            onTap: () => _exportToPdf(context),
          ),
          const SizedBox(height: 8),
          _SettingCard(
            icon: Icons.table_chart_rounded,
            iconColor: AppColors.income,
            title: 'Export ke Excel',
            subtitle: 'Data transaksi dalam format spreadsheet (.xlsx)',
            onTap: () => _exportToExcel(context),
          ),
          const SizedBox(height: 24),

          // === Section: Data & Backup ===
          const _SectionHeader(title: 'Data & Backup'),
          const SizedBox(height: 8),
          _SettingCard(
            icon: Icons.cloud_upload_rounded,
            iconColor: AppColors.primary,
            title: 'Backup Data',
            subtitle: 'Simpan backup database ke perangkat',
            onTap: () => _createBackup(context),
          ),
          const SizedBox(height: 8),
          _SettingCard(
            icon: Icons.cloud_download_rounded,
            iconColor: AppColors.warning,
            title: 'Restore Data',
            subtitle: 'Pulihkan data dari file backup (.db)',
            onTap: () => _restoreBackup(context),
          ),
          const SizedBox(height: 24),

          // === Section: Tentang ===
          const _SectionHeader(title: 'Tentang Aplikasi'),
          const SizedBox(height: 8),
          _SettingCard(
            icon: Icons.info_rounded,
            iconColor: AppColors.darkTextSecondary,
            title: 'FinTrack',
            subtitle: 'Versi 1.0.0 • Aplikasi Pencatatan Keuangan Offline',
            onTap: () {},
          ),
        ],
      ),
    );
  }

  /// Export laporan ke PDF.
  Future<void> _exportToPdf(BuildContext context) async {
    _showLoadingSnackbar(context, 'Menyiapkan laporan PDF...');

    try {
      final now = DateTime.now();
      final start = now.startOfMonth;
      final end = now.endOfMonth;

      // `GetTransactions` mengembalikan halaman + total rentang; untuk
      // ekspor kita pakai seluruh transaksi pada rentang ini.
      final page = await sl<GetTransactions>()(
        startDate: start,
        endDate: end,
      );

      final summary = await sl<GetSummary>()(
        startDate: start,
        endDate: end,
      );

      await sl<ExportService>().exportToPdf(
        transactions: page.transactions,
        summary: summary,
        period: DateFormatter.formatMonthYear(now),
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        'Export PDF gagal',
        error: e,
        stackTrace: stackTrace,
        name: 'SettingsPage',
      );
      if (context.mounted) {
        _showErrorSnackbar(context, 'Export gagal: ${e.toString()}');
      }
    }
  }

  /// Export data ke Excel.
  Future<void> _exportToExcel(BuildContext context) async {
    _showLoadingSnackbar(context, 'Menyiapkan file Excel...');

    try {
      final now = DateTime.now();
      final start = now.startOfMonth;
      final end = now.endOfMonth;

      // `GetTransactions` mengembalikan halaman + total rentang; untuk
      // ekspor kita pakai seluruh transaksi pada rentang ini.
      final page = await sl<GetTransactions>()(
        startDate: start,
        endDate: end,
      );

      final summary = await sl<GetSummary>()(
        startDate: start,
        endDate: end,
      );

      await sl<ExportService>().exportToExcel(
        transactions: page.transactions,
        summary: summary,
        period: DateFormatter.formatMonthYear(now),
      );
    } catch (e, stackTrace) {
      AppLogger.error(
        'Export Excel gagal',
        error: e,
        stackTrace: stackTrace,
        name: 'SettingsPage',
      );
      if (context.mounted) {
        _showErrorSnackbar(context, 'Export gagal: ${e.toString()}');
      }
    }
  }

  /// Membuat backup database.
  Future<void> _createBackup(BuildContext context) async {
    _showLoadingSnackbar(context, 'Membuat backup...');

    final result = await sl<BackupService>().createBackup();

    if (context.mounted) {
      _showResultSnackbar(context, result.message, result.success);
    }
  }

  /// Restore database dari backup.
  Future<void> _restoreBackup(BuildContext context) async {
    // Konfirmasi sebelum restore
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Restore Data',
      message: 'Semua data saat ini akan diganti dengan data backup. '
          'Yakin ingin melanjutkan?',
      confirmText: 'Restore',
      cancelText: 'Batal',
    );

    if (!confirmed) return;
    if (!context.mounted) return;

    _showLoadingSnackbar(context, 'Memulihkan data...');

    final result = await sl<BackupService>().restoreBackup();

    if (context.mounted) {
      _showResultSnackbar(context, result.message, result.success);

      // Jika berhasil, minta user restart
      if (result.success) {
        _showRestartDialog(context);
      }
    }
  }

  void _showLoadingSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            Text(message),
          ],
        ),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showResultSnackbar(BuildContext context, String message, bool success) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? AppColors.income : AppColors.expense,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorSnackbar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.expense,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showRestartDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Restart Diperlukan'),
        content: const Text(
          'Restore berhasil! Silakan tutup dan buka kembali '
          'aplikasi untuk memuat data yang dipulihkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// INTERNAL WIDGETS
// ============================================================

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
    );
  }
}

class _SettingCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Widget? trailing;

  const _SettingCard({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  }) : trailing = null;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Theme.of(context).cardTheme.color,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppColors.darkBorder
                : AppColors.lightBorder,
          ),
        ),
        child: Row(
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),

            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontSize: 15,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 12,
                        ),
                  ),
                ],
              ),
            ),

            // Trailing
            trailing ??
                Icon(
                  Icons.chevron_right_rounded,
                  color: Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                ),
          ],
        ),
      ),
    );
  }
}

/// Card khusus untuk toggle dark mode.
class _ThemeToggleCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      builder: (context, state) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).cardTheme.color,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkBorder
                  : AppColors.lightBorder,
            ),
          ),
          child: Column(
            children: [
              // === Opsi: System ===
              _ThemeOption(
                icon: Icons.brightness_auto_rounded,
                label: 'Ikuti Sistem',
                isSelected: state.themeMode == ThemeMode.system,
                onTap: () =>
                    context.read<ThemeCubit>().setThemeMode(ThemeMode.system),
              ),
              const Divider(height: 1),

              // === Opsi: Light ===
              _ThemeOption(
                icon: Icons.wb_sunny_rounded,
                label: 'Mode Terang',
                isSelected: state.themeMode == ThemeMode.light,
                onTap: () =>
                    context.read<ThemeCubit>().setThemeMode(ThemeMode.light),
              ),
              const Divider(height: 1),

              // === Opsi: Dark ===
              _ThemeOption(
                icon: Icons.nightlight_round,
                label: 'Mode Gelap',
                isSelected: state.themeMode == ThemeMode.dark,
                onTap: () =>
                    context.read<ThemeCubit>().setThemeMode(ThemeMode.dark),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ThemeOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _ThemeOption({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
            Icon(
              icon,
              size: 22,
              color: isSelected
                  ? AppColors.primary
                  : Theme.of(context).brightness == Brightness.dark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: isSelected ? AppColors.primary : null,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  ),
            ),
            const Spacer(),
            if (isSelected)
              const Icon(
                Icons.check_circle_rounded,
                color: AppColors.primary,
                size: 20,
              ),
          ],
        ),
      ),
    );
  }
}
