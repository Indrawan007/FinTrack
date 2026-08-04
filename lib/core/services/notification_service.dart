import 'package:flutter/material.dart' show Color, debugPrint;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

/// Service notifikasi lokal FinTrack.
///
/// Menggunakan **named parameters** sesuai API versi ^22.x
class NotificationService {
  // ── Singleton ─────────────────────────────────────────────
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  // ── IDs ───────────────────────────────────────────────────
  static const int _budgetWarningBaseId = 1000;
  static const int _budgetOverBaseId = 2000;
  static const int _dailyReminderId = 9000;

  // ── Channels ──────────────────────────────────────────────
  static const String _budgetChannelId = 'fintrack_budget';
  static const String _budgetChannelName = 'Peringatan Anggaran';
  static const String _reminderChannelId = 'fintrack_reminder';
  static const String _reminderChannelName = 'Pengingat Harian';

  // ============================================================
  // INITIALIZATION
  // ============================================================

  Future<void> initialize() async {
    if (_isInitialized) return;

    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    // ✅ FIX: 'settings' sebagai named parameter
    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse:
          _onBackgroundNotificationResponse,
    );

    await _createAndroidChannels();
    _isInitialized = true;
  }

  Future<bool> requestPermission() async {
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidImpl != null) {
      final granted = await androidImpl.requestNotificationsPermission();
      return granted ?? false;
    }
    return true;
  }

  // ============================================================
  // BUDGET NOTIFICATIONS
  // ============================================================

  /// Tampilkan notifikasi peringatan anggaran.
  Future<void> showBudgetWarning({
    required String categoryName,
    required double percentage,
    required bool isOverBudget,
  }) async {
    if (!_isInitialized) await initialize();

    final idSuffix = categoryName.hashCode.abs() % 1000;
    final notifId = isOverBudget
        ? _budgetOverBaseId + idSuffix
        : _budgetWarningBaseId + idSuffix;

    final title =
        isOverBudget ? '🔴 Anggaran Terlampaui!' : '🟡 Anggaran Hampir Habis';

    final body = isOverBudget
        ? 'Kategori "$categoryName" melebihi batas anggaran '
            '(${percentage.toStringAsFixed(1)}% terpakai).'
        : 'Kategori "$categoryName" sudah '
            '${percentage.toStringAsFixed(1)}% dari batas anggaran.';

    // ✅ Payload untuk deep link ke Budget page
    const payload = 'navigate:budget';

    await _plugin.show(
      id: notifId,
      title: title,
      body: body,
      notificationDetails: _buildDetails(
        channelId: _budgetChannelId,
        channelName: _budgetChannelName,
        importance:
            isOverBudget ? Importance.high : Importance.defaultImportance,
        priority: isOverBudget ? Priority.high : Priority.defaultPriority,
        color: isOverBudget ? const Color(0xFFEF4444) : const Color(0xFFF59E0B),
      ),
      payload: payload,
    );
  }

  Future<void> checkAndNotifyBudgets({
    required List<Map<String, dynamic>> budgetData,
  }) async {
    for (final item in budgetData) {
      final name = item['name'] as String;
      final percentage = item['percentage'] as double;
      final isOver = item['isOver'] as bool;

      if (isOver || percentage >= 80.0) {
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

  Future<void> scheduleDailyReminder({
    int hour = 20,
    int minute = 0,
  }) async {
    if (!_isInitialized) await initialize();

    await cancelDailyReminder();

    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }

    // ✅ FIX: semua named parameters
    await _plugin.zonedSchedule(
      id: _dailyReminderId,
      title: '📝 Jangan Lupa Catat!',
      body: 'Sudahkah kamu mencatat transaksi hari ini? '
          'Tap untuk membuka FinTrack.',
      scheduledDate: scheduled,
      notificationDetails: _buildDetails(
        channelId: _reminderChannelId,
        channelName: _reminderChannelName,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> cancelDailyReminder() async {
    // ✅ FIX: named parameter
    await _plugin.cancel(id: _dailyReminderId);
  }

  Future<void> cancel(int id) async {
    // ✅ FIX: named parameter
    await _plugin.cancel(id: id);
  }

  Future<void> cancelAll() async => _plugin.cancelAll();

  // ============================================================
  // PRIVATE HELPERS
  // ============================================================

  Future<void> _showInstant({
    required int id,
    required String title,
    required String body,
    required String channelId,
    required String channelName,
    required Importance importance,
    required Priority priority,
    Color? color,
  }) async {
    // ✅ FIX: show() dengan named parameters
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _buildDetails(
        channelId: channelId,
        channelName: channelName,
        importance: importance,
        priority: priority,
        color: color,
      ),
    );
  }

  NotificationDetails _buildDetails({
    required String channelId,
    required String channelName,
    required Importance importance,
    required Priority priority,
    Color? color,
  }) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: importance,
        priority: priority,
        color: color,
        styleInformation: const BigTextStyleInformation(''),
        icon: '@mipmap/ic_launcher',
        autoCancel: true,
      ),
      iOS: const DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );
  }

  Future<void> _createAndroidChannels() async {
    final androidImpl = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidImpl == null) return;

    await androidImpl.createNotificationChannel(
      const AndroidNotificationChannel(
        _budgetChannelId,
        _budgetChannelName,
        description: 'Peringatan anggaran mendekati atau melebihi batas',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        enableLights: true,
        ledColor: Color(0xFFEF4444),
      ),
    );

    await androidImpl.createNotificationChannel(
      const AndroidNotificationChannel(
        _reminderChannelId,
        _reminderChannelName,
        description: 'Pengingat harian untuk mencatat transaksi',
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: false,
      ),
    );
  }

  // ── Static Callbacks ──────────────────────────────────────

  static void _onNotificationResponse(NotificationResponse response) {
    debugPrint('[FinTrack Notif] id=${response.id}');
  }

  @pragma('vm:entry-point')
  static void _onBackgroundNotificationResponse(
    NotificationResponse response,
  ) {
    debugPrint('[FinTrack Notif BG] id=${response.id}');
  }
}
