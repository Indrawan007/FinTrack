import 'dart:async';

import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/budget_entity.dart';

/// Service yang otomatis memonitor budget dan mengirim notifikasi.
///
/// Cara kerja:
/// 1. Listen [DataChangeNotifier] untuk deteksi perubahan transaksi
/// 2. Setiap ada perubahan → cek semua budget aktif
/// 3. Kirim notifikasi jika ada budget yang:
///    - 🟡 Hampir habis (≥ 80%)
///    - 🔴 Melebihi limit (> 100%)
/// 4. Anti-spam: tidak notifikasi ulang kategori yang sama
///    dalam threshold yang sama pada hari yang sama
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

  /// Penunda pengecekan: beberapa perubahan transaksi beruntun (mis. import
  /// atau edit cepat) cukup memicu satu pengecekan anggaran.
  Timer? _pendingCheck;

  // ── Anti-spam Config ──────────────────────────────────────
  static const String _prefKeyPrefix = 'budget_notif_';

  /// Threshold notifikasi warning (persen).
  static const double _warningThreshold = 80.0;

  /// Threshold notifikasi over budget (persen).
  static const double _overThreshold = 100.0;

  // ============================================================
  // INITIALIZATION
  // ============================================================

  Future<void> initialize({
    required ManageBudget manageBudget,
    required NotificationService notificationService,
  }) async {
    if (_isInitialized) return;

    _manageBudget = manageBudget;
    _notificationService = notificationService;
    _prefs = await SharedPreferences.getInstance();

    // Listen perubahan transaksi
    _subscription = DataChangeNotifier().stream.listen(_onDataChange);

    _isInitialized = true;
  }

  void dispose() {
    _pendingCheck?.cancel();
    _subscription?.cancel();
  }

  // ============================================================
  // EVENT HANDLER
  // ============================================================

  void _onDataChange(DataChangeType type) {
    if (type != DataChangeType.transactionAdded &&
        type != DataChangeType.transactionUpdated) {
      return;
    }

    // Debounce: beri jeda singkat agar database selesai menulis, lalu
    // batalkan pengecekan sebelumnya bila masih menunggu. Sebelumnya tiap
    // perubahan menjadwalkan pengecekan sendiri, sehingga 5 transaksi yang
    // diubah beruntun = 5 kali hitung ulang semua anggaran.
    _pendingCheck?.cancel();
    _pendingCheck = Timer(_checkDelay, () {
      unawaited(checkAllBudgets());
    });
  }

  /// Jeda sebelum pengecekan, cukup untuk memastikan insert/update selesai.
  static const Duration _checkDelay = Duration(milliseconds: 300);

  // ============================================================
  // MAIN LOGIC
  // ============================================================

  /// Cek semua budget aktif dan kirim notifikasi jika perlu.
  Future<void> checkAllBudgets() async {
    if (!_isInitialized) return;

    try {
      // getActiveBudgetsWithUsage() sudah menyaring anggaran aktif.
      // Method ini otomatis:
      // - Ambil budget yang masih aktif (belum expired/archived)
      // - Hitung spentAmount aktual dari transaksi dalam periodenya
      final budgets = await _manageBudget.getActiveBudgetsWithUsage();

      // Loop dan cek setiap budget
      for (final budget in budgets) {
        // Skip budget yang belum aktif (upcoming)
        if (!budget.isActive) continue;

        await _checkSingleBudget(budget);
      }
    } catch (e, stackTrace) {
      // Silent fail - jangan sampai crash app, tapi tetap ada jejak log.
      AppLogger.error(
        'Gagal memeriksa anggaran',
        error: e,
        stackTrace: stackTrace,
        name: 'BudgetNotifier',
      );
    }
  }

  /// Cek satu budget dan kirim notifikasi jika perlu.
  Future<void> _checkSingleBudget(BudgetEntity budget) async {
    final categoryName = budget.categoryName ?? AppStrings.unknownCategory;
    final percentage = budget.usagePercentage * 100;

    // ═══ CASE 1: Melebihi limit (> 100%) ═══
    if (budget.isOverBudget) {
      final key = _buildKey(
        categoryName: categoryName,
        threshold: 'over',
      );

      if (!_shouldNotify(key)) return;

      await _notificationService.showBudgetWarning(
        categoryId: budget.categoryId,
        categoryName: categoryName,
        percentage: percentage,
        isOverBudget: true,
      );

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
        categoryId: budget.categoryId,
        categoryName: categoryName,
        percentage: percentage,
        isOverBudget: false,
      );

      await _markNotified(key);
      return;
    }

    // ═══ CASE 3: Di bawah threshold ═══
    // Reset flag agar bisa trigger lagi jika naik ke > 80%
    if (percentage < _warningThreshold) {
      await _resetNotificationFlags(categoryName);
    }
  }

  // ============================================================
  // ANTI-SPAM HELPERS
  // ============================================================

  /// Tanggal hari ini dalam format key: `yyyy-m-d` (tanpa padding).
  String get _todayKey {
    final today = DateTime.now();
    return '${today.year}-${today.month}-${today.day}';
  }

  /// Build key unik untuk notifikasi.
  ///
  /// Format: `budget_notif_{category}_{threshold}_{yyyy-mm-dd}`
  ///
  /// Termasuk tanggal supaya notifikasi bisa muncul lagi keesokan harinya.
  String _buildKey({
    required String categoryName,
    required String threshold,
  }) {
    return '$_prefKeyPrefix${categoryName}_${threshold}_$_todayKey';
  }

  /// Cek apakah boleh notifikasi (belum notif hari ini).
  bool _shouldNotify(String key) {
    return !(_prefs.getBool(key) ?? false);
  }

  /// Tandai bahwa sudah notifikasi, lalu buang flag hari-hari sebelumnya.
  Future<void> _markNotified(String key) async {
    await _prefs.setBool(key, true);
    await _pruneOldKeys();
  }

  /// Hapus flag notifikasi yang bukan milik hari ini.
  ///
  /// Key memuat tanggal, jadi tanpa pruning preferensi tumbuh satu entri per
  /// kategori per ambang **per hari** dan tidak pernah menyusut. Flag hari
  /// lain sudah tidak dipakai: notifikasi memang boleh muncul lagi besok.
  Future<void> _pruneOldKeys() async {
    final suffix = '_$_todayKey';
    for (final key in _prefs.getKeys().toList()) {
      if (!key.startsWith(_prefKeyPrefix)) continue;
      if (key.endsWith(suffix)) continue;
      await _prefs.remove(key);
    }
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

  /// Reset semua flag notifikasi.
  ///
  /// Berguna jika ingin re-trigger semua notifikasi untuk testing.
  Future<void> resetAllFlags() async {
    final keys = _prefs.getKeys();
    for (final key in keys) {
      if (key.startsWith(_prefKeyPrefix)) {
        await _prefs.remove(key);
      }
    }
  }
}
