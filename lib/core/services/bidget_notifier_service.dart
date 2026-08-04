import 'dart:async';

import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entites/budget_entity.dart';

/// Service yang otomatis memonitor budget dan mengirim notifikasi.
///
/// Cara kerja:
/// 1. Listen [DataChangeNotifier] untuk deteksi perubahan transaksi
/// 2. Setiap ada perubahan → cek semua budget bulan ini
/// 3. Kirim notifikasi jika ada budget yang:
///    - 🟡 Hampir habis (≥ 80%)
///    - 🔴 Melebihi limit (> 100%)
/// 4. Anti-spam: tidak notifikasi ulang kategori yang sama
///    dalam threshold yang sama pada hari yang sama
///
/// Cara penggunaan:
/// ```dart
/// // Di main.dart, setelah initDependencies
/// await BudgetNotifierService().initialize();
/// ```
class BudgetNotifierService {
  // ── Singleton ─────────────────────────────────────────────
  static final BudgetNotifierService _instance =
      BudgetNotifierService._internal();
  factory BudgetNotifierService() => _instance;
  BudgetNotifierService._internal();

  // ── Dependencies ──────────────────────────────────────────
  late final ManageBudget _manageBudget;
  late final NotificationService _notificationService;
  late final SharedPreferences _prefs;

  StreamSubscription<DataChangeType>? _subscription;
  bool _isInitialized = false;

  // ── Anti-spam Config ──────────────────────────────────────
  static const String _prefKeyPrefix = 'budget_notif_';

  /// Threshold notifikasi warning (persen).
  static const double _warningThreshold = 80.0;

  /// Threshold notifikasi over budget (persen).
  static const double _overThreshold = 100.0;

  // ============================================================
  // INITIALIZATION
  // ============================================================

  /// Inisialisasi service.
  ///
  /// [manageBudget] dan [notificationService] biasanya di-inject
  /// dari service locator.
  Future<void> initialize({
    required ManageBudget manageBudget,
    required NotificationService notificationService,
  }) async {
    if (_isInitialized) return;

    _manageBudget = manageBudget;
    _notificationService = notificationService;
    _prefs = await SharedPreferences.getInstance();

    // ✅ Listen perubahan transaksi
    _subscription = DataChangeNotifier().stream.listen(_onDataChange);

    _isInitialized = true;
  }

  /// Dispose subscription (dipanggil saat app terminate).
  void dispose() {
    _subscription?.cancel();
  }

  // ============================================================
  // EVENT HANDLER
  // ============================================================

  /// Handler saat ada perubahan data.
  ///
  /// Trigger pengecekan budget hanya untuk event terkait transaksi.
  void _onDataChange(DataChangeType type) {
    if (type == DataChangeType.transactionAdded ||
        type == DataChangeType.transactionUpdated) {
      // Delay sedikit agar database sudah update penuh
      Future.delayed(
        const Duration(milliseconds: 300),
        checkAllBudgets,
      );
    }
  }

  // ============================================================
  // MAIN LOGIC
  // ============================================================

  /// Cek semua budget bulan ini dan kirim notifikasi jika perlu.
  ///
  /// Dipanggil otomatis saat ada transaksi baru,
  /// atau bisa dipanggil manual dari UI.
  Future<void> checkAllBudgets() async {
    if (!_isInitialized) return;

    try {
      final now = DateTime.now();
      final budgets = await _manageBudget.getBudgetsWithUsage(
        month: now.month,
        year: now.year,
      );

      for (final budget in budgets) {
        await _checkSingleBudget(budget);
      }
    } catch (e) {
      // Silent fail - jangan sampai crash app
      // ignore: avoid_print
      print('[BudgetNotifier] Error: $e');
    }
  }

  /// Cek satu budget dan kirim notifikasi jika perlu.
  Future<void> _checkSingleBudget(BudgetEntity budget) async {
    final categoryName = budget.categoryName ?? 'Unknown';
    final percentage = budget.usagePercentage * 100;

    // ═══ CASE 1: Melebihi limit (> 100%) ═══
    if (budget.isOverBudget) {
      final key = _buildKey(
        categoryName: categoryName,
        threshold: 'over',
      );

      // Cek apakah sudah pernah notifikasi hari ini
      if (!_shouldNotify(key)) return;

      // Kirim notifikasi over budget
      await _notificationService.showBudgetWarning(
        categoryName: categoryName,
        percentage: percentage,
        isOverBudget: true,
      );

      // Tandai sudah notifikasi
      await _markNotified(key);
      return;
    }

    // ═══ CASE 2: Hampir habis (80% - 99%) ═══
    if (percentage >= _warningThreshold && percentage < _overThreshold) {
      final key = _buildKey(
        categoryName: categoryName,
        threshold: 'warning',
      );

      if (!_shouldNotify(key)) return;

      await _notificationService.showBudgetWarning(
        categoryName: categoryName,
        percentage: percentage,
        isOverBudget: false,
      );

      await _markNotified(key);
      return;
    }

    // ═══ CASE 3: Di bawah threshold ═══
    // Reset flag notifikasi agar bisa trigger lagi jika naik ke > 80%
    if (percentage < _warningThreshold) {
      await _resetNotificationFlags(categoryName);
    }
  }

  // ============================================================
  // ANTI-SPAM HELPERS
  // ============================================================

  /// Build key unik untuk notifikasi.
  ///
  /// Format: `budget_notif_{category}_{threshold}_{yyyy-mm-dd}`
  ///
  /// Termasuk tanggal supaya notifikasi bisa muncul lagi keesokan harinya.
  String _buildKey({
    required String categoryName,
    required String threshold,
  }) {
    final today = DateTime.now();
    final dateStr = '${today.year}-${today.month}-${today.day}';
    return '$_prefKeyPrefix${categoryName}_${threshold}_$dateStr';
  }

  /// Cek apakah boleh notifikasi (belum notif hari ini).
  bool _shouldNotify(String key) {
    return !(_prefs.getBool(key) ?? false);
  }

  /// Tandai bahwa sudah notifikasi.
  Future<void> _markNotified(String key) async {
    await _prefs.setBool(key, true);
  }

  /// Reset flag notifikasi untuk kategori tertentu.
  ///
  /// Dipanggil saat budget kembali di bawah 80%,
  /// misal setelah user hapus transaksi besar.
  Future<void> _resetNotificationFlags(String categoryName) async {
    final keys = _prefs.getKeys();
    for (final key in keys) {
      if (key.contains('$_prefKeyPrefix$categoryName')) {
        await _prefs.remove(key);
      }
    }
  }

  /// Reset semua flag notifikasi (utility method).
  ///
  /// Berguna jika ingin re-trigger semua notifikasi.
  Future<void> resetAllFlags() async {
    final keys = _prefs.getKeys();
    for (final key in keys) {
      if (key.startsWith(_prefKeyPrefix)) {
        await _prefs.remove(key);
      }
    }
  }
}
