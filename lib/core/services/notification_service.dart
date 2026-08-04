import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Service untuk mengelola notifikasi lokal.
///
/// Fitur notifikasi:
/// - 🔴 Peringatan budget melebihi limit
/// - 🟡 Peringatan budget mendekati limit (>= 80%)
/// - 📅 Pengingat input transaksi harian (opsional)
///
/// Penggunaan:
/// ```dart
/// final service = NotificationService();
/// await service.initialize();
/// await service.showBudgetWarning(
///   categoryName: 'Makanan',
///   percentage: 95.0,
///   isOverBudget: false,
/// );
/// ```
class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  // ── Notification IDs ──────────────────────────────────────
  static const int _budgetWarningBaseId = 1000;
  static const int _budgetOverBaseId = 2000;
  static const int _dailyReminderBaseId = 9000;

  // ── Channel IDs ───────────────────────────────────────────
  static const String _budgetChannelId = 'fintrack_budget';
  static const String _reminderChannelId = 'fintrack_reminder';

  // ============================================================
  // INITIALIZATION
  // ============================================================

  /// Inisialisasi plugin notifikasi.
  ///
  /// Harus dipanggil sekali saat app startup (di [main.dart]).
  Future<void> initialize() async {
    if (_isInitialized) return;

    // Init timezone
    tz.initializeTimeZones();

    // Android settings
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // iOS settings
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Buat notification channels (Android 8+)
    await _createChannels();

    _isInitialized = true;
  }

  /// Meminta izin notifikasi (Android 13+).
  Future<bool> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return granted ?? false;
    }
    return true;
  }

  // ============================================================
  // BUDGET NOTIFICATIONS
  // ============================================================

  /// Menampilkan notifikasi peringatan budget.
  ///
  /// [categoryName] : Nama kategori budget
  /// [percentage]   : Persentase penggunaan (0-100+)
  /// [isOverBudget] : true jika sudah melebihi limit
  Future<void> showBudgetWarning({
    required String categoryName,
    required double percentage,
    required bool isOverBudget,
  }) async {
    if (!_isInitialized) await initialize();

    final notifId = isOverBudget
        ? _budgetOverBaseId + categoryName.hashCode.abs() % 1000
        : _budgetWarningBaseId + categoryName.hashCode.abs() % 1000;

    final title =
        isOverBudget ? '🔴 Anggaran Terlampaui!' : '🟡 Anggaran Hampir Habis';

    final body = isOverBudget
        ? 'Kategori "$categoryName" sudah melebihi batas anggaran '
            '(${percentage.toStringAsFixed(1)}% terpakai)'
        : 'Kategori "$categoryName" sudah terpakai '
            '${percentage.toStringAsFixed(1)}% dari anggaran';

    await _show(
      id: notifId,
      title: title,
      body: body,
      channelId: _budgetChannelId,
      importance: isOverBudget ? Importance.high : Importance.defaultImportance,
      priority: isOverBudget ? Priority.high : Priority.defaultPriority,
      color: isOverBudget ? const Color(0xFFEF4444) : const Color(0xFFF59E0B),
    );
  }

  /// Menampilkan notifikasi untuk beberapa budget sekaligus.
  ///
  /// Digunakan saat app di-resume untuk mengecek semua budget.
  Future<void> checkAndNotifyBudgets({
    required List<Map<String, dynamic>> budgetData,
  }) async {
    for (final budget in budgetData) {
      final name = budget['name'] as String;
      final percentage = budget['percentage'] as double;
      final isOver = budget['isOver'] as bool;

      if (isOver || percentage >= 80) {
        await showBudgetWarning(
          categoryName: name,
          percentage: percentage,
          isOverBudget: isOver,
        );
      }
    }
  }

  // ============================================================
  // DAILY REMINDER
  // ============================================================

  /// Menjadwalkan pengingat harian untuk input transaksi.
  ///
  /// [hour]   : Jam pengingat (0-23)
  /// [minute] : Menit pengingat (0-59)
  Future<void> scheduleDailyReminder({
    int hour = 20,
    int minute = 0,
  }) async {
    if (!_isInitialized) await initialize();

    // Cancel pengingat sebelumnya jika ada
    await cancelDailyReminder();

    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    // Jika waktu sudah lewat hari ini, jadwalkan besok
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      _dailyReminderBaseId,
      '📝 Jangan Lupa Catat!',
      'Sudahkah kamu mencatat pengeluaran hari ini? '
          'Tap untuk membuka FinTrack.',
      scheduledDate,
      _buildNotifDetails(
        channelId: _reminderChannelId,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time, // Repeat daily
    );
  }

  /// Membatalkan pengingat harian.
  Future<void> cancelDailyReminder() async {
    await _plugin.cancel(_dailyReminderBaseId);
  }

  // ============================================================
  // CANCEL & CLEAR
  // ============================================================

  /// Membatalkan semua notifikasi.
  Future<void> cancelAll() async {
    await _plugin.cancelAll();
  }

  /// Membatalkan notifikasi berdasarkan [id].
  Future<void> cancel(int id) async {
    await _plugin.cancel(id);
  }

  // ============================================================
  // PRIVATE HELPERS
  // ============================================================

  /// Membuat notification channels untuk Android 8.0+.
  Future<void> _createChannels() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (android == null) return;

    // Channel: Budget Warning
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        _budgetChannelId,
        'Peringatan Anggaran',
        description: 'Notifikasi ketika anggaran mendekati atau melebihi batas',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );

    // Channel: Daily Reminder
    await android.createNotificationChannel(
      const AndroidNotificationChannel(
        _reminderChannelId,
        'Pengingat Harian',
        description: 'Pengingat untuk mencatat transaksi harian',
        importance: Importance.defaultImportance,
      ),
    );
  }

  /// Menampilkan notifikasi.
  Future<void> _show({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required Importance importance,
    required Priority priority,
    Color? color,
  }) async {
    await _plugin.show(
      id,
      title,
      body,
      _buildNotifDetails(
        channelId: channelId,
        importance: importance,
        priority: priority,
        color: color,
      ),
    );
  }

  /// Membangun NotificationDetails untuk Android & iOS.
  NotificationDetails _buildNotifDetails({
    required String channelId,
    required Importance importance,
    required Priority priority,
    Color? color,
  }) {
    final android = AndroidNotificationDetails(
      channelId,
      channelId == _budgetChannelId
          ? 'Peringatan Anggaran'
          : 'Pengingat Harian',
      importance: importance,
      priority: priority,
      color: color,
      styleInformation: const BigTextStyleInformation(''),
      icon: '@mipmap/ic_launcher',
    );

    const ios = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    return NotificationDetails(android: android, iOS: ios);
  }

  /// Handler saat notifikasi di-tap.
  void _onNotificationTap(NotificationResponse response) {
    // Navigasi ke halaman tertentu bisa ditambahkan di sini
    // menggunakan GoRouter atau NavigationService
  }
}

// ── Color import (karena tidak import material) ──────────────
class Color {
  final int value;
  const Color(this.value);
}
