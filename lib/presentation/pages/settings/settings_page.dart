import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/backup_service.dart';
import 'package:fintrack/core/services/export_service.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/core/utils/extensions.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:fintrack/presentation/widgets/confirm_dialog.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/usecases/get_transaction.dart';
import 'widgets/export_period_dialog.dart';
import 'widgets/setting_card.dart';
import 'widgets/settings_section_header.dart';
import 'widgets/theme_toggle_card.dart';

/// Halaman pengaturan aplikasi.
///
/// Fitur yang tersedia:
/// - 🌙 Toggle Dark Mode
/// - 📄 Export ke PDF
/// - 📊 Export ke Excel
/// - 💾 Backup Database
/// - 📂 Restore Database
///
/// Ekspor/backup/restore berjalan lama, jadi halaman menyimpan status sibuk
/// ([_isBusy]) dan mengabaikan ketukan berikutnya selama proses berjalan —
/// dulu tap ganda bisa membuat dua file PDF atau dua backup sekaligus.
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  /// `true` selama ekspor/backup/restore berjalan.
  bool _isBusy = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppStrings.titleSettings),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // === Section: Tampilan ===
          const SettingsSectionHeader(title: AppStrings.settingsAppearance),
          const SizedBox(height: 8),
          const ThemeToggleCard(),
          const SizedBox(height: 24),

          // === Section: Ekspor Laporan ===
          const SettingsSectionHeader(title: AppStrings.settingsExport),
          const SizedBox(height: 8),
          SettingCard(
            icon: Icons.picture_as_pdf_rounded,
            iconColor: AppColors.expense,
            title: AppStrings.exportPdf,
            subtitle: AppStrings.exportPdfSub,
            onTap: _exportToPdf,
          ),
          const SizedBox(height: 8),
          SettingCard(
            icon: Icons.table_chart_rounded,
            iconColor: AppColors.income,
            title: AppStrings.exportExcel,
            subtitle: AppStrings.exportExcelSub,
            onTap: _exportToExcel,
          ),
          const SizedBox(height: 24),

          // === Section: Data & Backup ===
          const SettingsSectionHeader(title: AppStrings.settingsData),
          const SizedBox(height: 8),
          SettingCard(
            icon: Icons.cloud_upload_rounded,
            iconColor: AppColors.primary,
            title: AppStrings.backupData,
            subtitle: AppStrings.backupDataSub,
            onTap: _createBackup,
          ),
          const SizedBox(height: 8),
          SettingCard(
            icon: Icons.cloud_download_rounded,
            iconColor: AppColors.warning,
            title: AppStrings.restoreData,
            subtitle: AppStrings.restoreDataSub,
            onTap: _restoreBackup,
          ),
          const SizedBox(height: 24),

          // === Section: Tentang ===
          const SettingsSectionHeader(title: AppStrings.settingsAbout),
          const SizedBox(height: 8),
          SettingCard(
            icon: Icons.info_rounded,
            iconColor: AppColors.darkTextSecondary,
            title: AppStrings.appName,
            subtitle: AppStrings.aboutSub,
            onTap: () {},
          ),
        ],
      ),
    );
  }

  /// Jalankan [action] sekali saja sambil menampilkan snackbar proses.
  ///
  /// Selama [action] berjalan, [_isBusy] `true` sehingga ketukan berikutnya
  /// (dari kartu mana pun) diabaikan.
  Future<void> _runExclusive({
    required String loadingMessage,
    required Future<void> Function() action,
  }) async {
    if (_isBusy) return;

    setState(() => _isBusy = true);
    _showLoadingSnackbar(loadingMessage);

    try {
      await action();
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  /// Export laporan ke PDF.
  Future<void> _exportToPdf() => _export(_ExportFormat.pdf);

  /// Export data ke Excel.
  Future<void> _exportToExcel() => _export(_ExportFormat.excel);

  /// Ekspor untuk bulan yang dipilih user.
  ///
  /// Dulu periode dipaku ke bulan berjalan tanpa memberi tahu user (audit E9),
  /// sehingga transaksi bulan lain tidak bisa diekspor. Jumlah baris juga
  /// dibatasi [ExportService.maxTransactions]: laporan dibangun di main
  /// isolate, jadi ribuan baris sekaligus berisiko membuat UI berhenti
  /// merespons.
  Future<void> _export(_ExportFormat format) async {
    final month = await ExportPeriodDialog.show(context);
    if (month == null || !mounted) return;

    final start = month.startOfMonth;
    final end = month.endOfMonth;
    final period = DateFormatter.formatMonthYear(month);

    return _runExclusive(
      loadingMessage: format == _ExportFormat.pdf
          ? AppStrings.preparingPdf
          : AppStrings.preparingExcel,
      action: () async {
        try {
          // `GetTransactions` mengembalikan halaman + total rentang; untuk
          // ekspor kita pakai seluruh transaksi pada rentang ini.
          final page = await sl<GetTransactions>()(
            startDate: start,
            endDate: end,
          );

          if (page.transactions.length > ExportService.maxTransactions) {
            if (!mounted) return;
            _showErrorSnackbar(
              AppStrings.exportTooManyRows(
                page.transactions.length,
                ExportService.maxTransactions,
              ),
            );
            return;
          }

          final summary = await sl<GetSummary>()(
            startDate: start,
            endDate: end,
          );

          final exportService = sl<ExportService>();
          if (format == _ExportFormat.pdf) {
            await exportService.exportToPdf(
              transactions: page.transactions,
              summary: summary,
              period: period,
            );
          } else {
            await exportService.exportToExcel(
              transactions: page.transactions,
              summary: summary,
              period: period,
            );
          }
        } catch (e, stackTrace) {
          AppLogger.error(
            format == _ExportFormat.pdf
                ? AppStrings.exportPdfFailed
                : AppStrings.exportExcelFailed,
            error: e,
            stackTrace: stackTrace,
            name: 'SettingsPage',
          );
          // Detail teknis sudah masuk AppLogger; user cukup pesan yang ramah.
          if (!mounted) return;
          _showErrorSnackbar(AppStrings.exportFailed);
        }
      },
    );
  }

  /// Membuat backup database.
  Future<void> _createBackup() {
    return _runExclusive(
      loadingMessage: AppStrings.creatingBackup,
      action: () async {
        final result = await sl<BackupService>().createBackup();

        if (!mounted) return;
        _showResultSnackbar(result.message, result.success);
      },
    );
  }

  /// Restore database dari backup.
  Future<void> _restoreBackup() async {
    if (_isBusy) return;

    // Konfirmasi sebelum restore
    final confirmed = await ConfirmDialog.show(
      context,
      title: AppStrings.restoreData,
      message: AppStrings.restoreConfirmMessage,
      confirmText: AppStrings.restore,
      cancelText: AppStrings.cancel,
    );

    if (!confirmed || !mounted) return;

    await _runExclusive(
      loadingMessage: AppStrings.restoringData,
      action: () async {
        final result = await sl<BackupService>().restoreBackup();

        if (!mounted) return;
        _showResultSnackbar(result.message, result.success);

        // Jika berhasil, minta user restart
        if (result.success) {
          _showRestartDialog();
        }
      },
    );
  }

  void _showLoadingSnackbar(String message) {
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
        // Proses bisa lebih lama dari snackbar biasa; snackbar ini ditutup
        // sendiri saat hasilnya tampil (`hideCurrentSnackBar`).
        duration: const Duration(minutes: 1),
      ),
    );
  }

  void _showResultSnackbar(String message, bool success) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? AppColors.income : AppColors.expense,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showErrorSnackbar(String message) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.expense,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _showRestartDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text(AppStrings.restartRequired),
        content: const Text(AppStrings.restoreSuccessMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(AppStrings.ok),
          ),
        ],
      ),
    );
  }
}

/// Format laporan yang bisa diekspor.
enum _ExportFormat { pdf, excel }
