import 'dart:ui' show Color;

import 'package:fintrack/core/constants/notification_strings.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;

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

  /// Mengembalikan status inisialisasi ke kondisi awal.
  ///
  /// Hanya untuk test: instance ini singleton, jadi tanpa reset kasus kedua
  /// akan melewati `initialize()` dan channel tidak tercatat lagi.
  @visibleForTesting
  void resetForTesting() => _isInitialized = false;

  // ── IDs ───────────────────────────────────────────────────
  static const int _budgetWarningBaseId = 1000;
  static const int _budgetOverBaseId = 2000;

  // ── Channels ──────────────────────────────────────────────
  static const String _budgetChannelId = 'fintrack_budget';
  static const String _budgetChannelName = NotificationStrings.channelBudget;
  static const String _reminderChannelId = 'fintrack_reminder';
  static const String _reminderChannelName =
      NotificationStrings.channelReminder;

  // ============================================================
  // INITIALIZATION
  // ============================================================

  Future<void> initialize() async {
    if (_isInitialized) return;

    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // Izin TIDAK diminta saat inisialisasi: dialog izin di awal aplikasi
    // tanpa konteks mudah ditolak. Permintaan dilakukan saat user benar-benar
    // butuh notifikasi (lihat [requestPermissionOnce]).
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const initSettings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    // API v22 memakai named parameter `settings`.
    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onNotificationResponse,
      onDidReceiveBackgroundNotificationResponse:
          _onBackgroundNotificationResponse,
    );

    await _createAndroidChannels();
    _isInitialized = true;
  }

  /// Kunci preferensi: dialog izin sudah pernah ditampilkan.
  static const String _permissionAskedKey = 'notif_permission_asked';

  /// Minta izin notifikasi **saat dibutuhkan**, dan hanya sekali.
  ///
  /// Dipanggil ketika user membuat anggaran pertama (di situlah notifikasi
  /// mulai relevan). Setelah ditolak, tidak ditanyakan lagi — user bisa
  /// mengaktifkannya lewat pengaturan sistem.
  Future<bool> requestPermissionOnce() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_permissionAskedKey) ?? false) return false;

    final granted = await requestPermission();
    await prefs.setBool(_permissionAskedKey, true);
    return granted;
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

    final percent = percentage.toStringAsFixed(1);
    final title = isOverBudget
        ? NotificationStrings.budgetOverTitle
        : NotificationStrings.budgetNearTitle;

    final body = isOverBudget
        ? NotificationStrings.budgetOverBody(categoryName, percent)
        : NotificationStrings.budgetNearBody(categoryName, percent);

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

  Future<void> cancel(int id) async {
    // API v22 memakai named parameter `id`.
    await _plugin.cancel(id: id);
  }

  Future<void> cancelAll() async => _plugin.cancelAll();

  // ============================================================
  // PRIVATE HELPERS
  // ============================================================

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
        description: NotificationStrings.channelBudgetDescription,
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
        description: NotificationStrings.channelReminderDescription,
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: false,
      ),
    );
  }

  // ── Static Callbacks ──────────────────────────────────────

  static void _onNotificationResponse(NotificationResponse response) {
    AppLogger.debug('Notifikasi disentuh: id=${response.id}', name: 'Notif');
  }

  @pragma('vm:entry-point')
  static void _onBackgroundNotificationResponse(
    NotificationResponse response,
  ) {
    AppLogger.debug(
      'Notifikasi disentuh di background: id=${response.id}',
      name: 'Notif',
    );
  }
}
