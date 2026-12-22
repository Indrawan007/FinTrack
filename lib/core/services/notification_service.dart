import 'dart:async';
import 'dart:ui' show Color;

import 'package:fintrack/core/constants/notification_strings.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service notifikasi lokal FinTrack.
///
/// Menggunakan **named parameters** sesuai API versi ^22.x
///
/// **Ruang lingkup:** hanya peringatan anggaran (mendekati/melewati batas)
/// yang dipakai. Pengingat harian terjadwal dulu disiapkan setengah jalan
/// (channel `fintrack_reminder`, izin `RECEIVE_BOOT_COMPLETED`) tanpa pernah
/// dipanggil; semuanya dilepas supaya tidak ada izin/channel menganggur.
/// Kalau fitur pengingat mau dibuat, tambahkan `zonedSchedule` + channel
/// sendiri beserta izinnya di sini dan di `AndroidManifest.xml`.
class NotificationService {
  // ── Singleton ─────────────────────────────────────────────
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  /// Aliran payload notifikasi yang diketuk user.
  ///
  /// `NotificationService` tidak tahu apa-apa soal navigasi; pemetaan payload
  /// ke halaman dilakukan pemanggil (lihat `main.dart`). Sebelumnya payload
  /// `navigate:budget` dipasang di notifikasi tetapi tidak pernah dibaca,
  /// sehingga mengetuk notifikasi tidak membuka halaman Anggaran.
  final StreamController<String> _payloadController =
      StreamController<String>.broadcast();

  /// Payload `navigate:budget` — dipakai notifikasi anggaran.
  static const String payloadNavigateBudget = 'navigate:budget';

  /// Aliran payload dari notifikasi yang diketuk.
  Stream<String> get payloads => _payloadController.stream;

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

  // ============================================================
  // INITIALIZATION
  // ============================================================

  Future<void> initialize() async {
    if (_isInitialized) return;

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
  ///
  /// Flag "sudah ditanya" hanya diset bila dialog izin **benar-benar**
  /// ditampilkan. Sebelum diperbaiki, flag tetap diset walau platform tidak
  /// punya jalur permintaan (iOS/macOS), sehingga user tidak akan pernah
  /// ditanya lagi padahal belum pernah melihat dialognya.
  Future<bool> requestPermissionOnce() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_permissionAskedKey) ?? false) return false;

    final outcome = await _requestPermission();
    if (outcome.asked) {
      await prefs.setBool(_permissionAskedKey, true);
    }
    return outcome.granted;
  }

  /// Minta izin notifikasi sesuai platform.
  Future<bool> requestPermission() async =>
      (await _requestPermission()).granted;

  Future<_PermissionOutcome> _requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) {
      final granted = await android.requestNotificationsPermission();
      return _PermissionOutcome(asked: true, granted: granted ?? false);
    }

    // iOS/macOS memakai API berbeda: `requestNotificationsPermission()` hanya
    // ada di Android. Tanpa cabang ini, dialog izin tidak pernah muncul di
    // iPhone dan peringatan anggaran tidak akan terlihat sama sekali.
    final ios = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) {
      final granted = await ios.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return _PermissionOutcome(asked: true, granted: granted ?? false);
    }

    final macos = _plugin.resolvePlatformSpecificImplementation<
        MacOSFlutterLocalNotificationsPlugin>();
    if (macos != null) {
      final granted = await macos.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
      return _PermissionOutcome(asked: true, granted: granted ?? false);
    }

    // Platform tanpa dialog izin (mis. desktop/Web): notifikasi dianggap
    // diizinkan dan tidak ada yang perlu ditandai "sudah ditanya".
    return const _PermissionOutcome(asked: false, granted: true);
  }

  // ============================================================
  // BUDGET NOTIFICATIONS
  // ============================================================

  /// Tampilkan notifikasi peringatan anggaran.
  ///
  /// [categoryId] dipakai untuk ID notifikasi, bukan nama: dua kategori yang
  /// kebetulan bernama sama dulu berbagi ID sehingga notifikasi yang satu
  /// menimpa yang lain. Kunci berupa ID juga membuat ID tidak berubah antar
  /// proses (hash FNV-1a di bawah deterministik, `String.hashCode` tidak
  /// dijamin begitu).
  Future<void> showBudgetWarning({
    required String categoryId,
    required String categoryName,
    required double percentage,
    required bool isOverBudget,
  }) async {
    if (!_isInitialized) await initialize();

    final idSuffix = _stableHash(categoryId) % 1000;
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

    // Payload untuk deep link ke Budget page (dibaca `payloads`).
    const payload = payloadNavigateBudget;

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
  }

  // ── Static Callbacks ──────────────────────────────────────

  static void _onNotificationResponse(NotificationResponse response) {
    AppLogger.debug('Notifikasi disentuh: id=${response.id}', name: 'Notif');
    _instance.handlePayload(response.payload);
  }

  /// Hash FNV-1a 32-bit — stabil antar proses & versi Dart.
  ///
  /// `String.hashCode` di Dart hanya stabil dalam satu proses, jadi ID
  /// notifikasi bisa berubah setelah aplikasi di-restart.
  static int _stableHash(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash;
  }

  /// Teruskan payload ke pendengar (kalau ada).
  @visibleForTesting
  void handlePayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    if (_payloadController.isClosed) return;
    _payloadController.add(payload);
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

/// Hasil permintaan izin notifikasi.
///
/// [asked] menandai apakah dialog izin benar-benar ditampilkan platform —
/// hanya saat itulah preferensi "sudah ditanya" boleh disimpan.
class _PermissionOutcome {
  const _PermissionOutcome({required this.asked, required this.granted});

  final bool asked;
  final bool granted;
}
