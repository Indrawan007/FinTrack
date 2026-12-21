import 'package:flutter/material.dart' show Color, debugPrint;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
