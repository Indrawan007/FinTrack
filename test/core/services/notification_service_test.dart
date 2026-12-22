import 'dart:ui' show Color;

import 'package:fintrack/core/constants/notification_strings.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Satu notifikasi yang "dikirim" ke plugin palsu.
class _ShownNotification {
  const _ShownNotification({
    required this.id,
    required this.title,
    required this.body,
    required this.details,
    required this.payload,
  });

  final int id;
  final String? title;
  final String? body;
  final AndroidNotificationDetails? details;
  final String? payload;
}

/// Plugin Android palsu: mencatat panggilan, tidak menyentuh platform.
///
/// Dipasang lewat `FlutterLocalNotificationsPlatform.instance`, sehingga
/// `resolvePlatformSpecificImplementation<Android...>()` mengembalikannya
/// ketika target platform di-set Android.
class _FakeNotificationPlugin extends AndroidFlutterLocalNotificationsPlugin {
  final List<_ShownNotification> shown = [];
  final List<AndroidNotificationChannel> channels = [];
  int initializeCalls = 0;
  int permissionCalls = 0;
  bool? permissionResult;
  DidReceiveNotificationResponseCallback? onResponse;
  DidReceiveBackgroundNotificationResponseCallback? onBackgroundResponse;

  @override
  Future<bool> initialize({
    required AndroidInitializationSettings settings,
    DidReceiveNotificationResponseCallback? onDidReceiveNotificationResponse,
    DidReceiveBackgroundNotificationResponseCallback?
        onDidReceiveBackgroundNotificationResponse,
  }) async {
    initializeCalls++;
    onResponse = onDidReceiveNotificationResponse;
    onBackgroundResponse = onDidReceiveBackgroundNotificationResponse;
    return true;
  }

  @override
  Future<bool?> requestNotificationsPermission() async {
    permissionCalls++;
    return permissionResult;
  }

  @override
  Future<void> createNotificationChannel(
    AndroidNotificationChannel notificationChannel,
  ) async {
    channels.add(notificationChannel);
  }

  @override
  Future<void> show({
    required int id,
    String? title,
    String? body,
    AndroidNotificationDetails? notificationDetails,
    String? payload,
  }) async {
    shown.add(
      _ShownNotification(
        id: id,
        title: title,
        body: body,
        details: notificationDetails,
        payload: payload,
      ),
    );
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeNotificationPlugin plugin;
  late NotificationService service;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    SharedPreferences.setMockInitialValues({});
    plugin = _FakeNotificationPlugin();
    FlutterLocalNotificationsPlatform.instance = plugin;
    service = NotificationService();
    service.resetForTesting();
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  test('initialize membuat satu channel Android sekali saja', () async {
    await service.initialize();

    expect(plugin.initializeCalls, 1);
    // Channel pengingat harian sudah dilepas: fiturnya tidak pernah dipakai,
    // jadi tidak perlu channel kosong di pengaturan notifikasi Android.
    expect(
      plugin.channels.map((channel) => channel.id),
      ['fintrack_budget'],
    );

    final budget = plugin.channels.single;
    expect(budget.name, NotificationStrings.channelBudget);
    expect(budget.description, NotificationStrings.channelBudgetDescription);
    expect(budget.importance, Importance.high);
    expect(budget.enableVibration, isTrue);

    // Panggilan kedua tidak mengulang inisialisasi maupun pembuatan channel.
    await service.initialize();
    expect(plugin.initializeCalls, 1);
    expect(plugin.channels, hasLength(1));
  });

  test('showBudgetWarning mendekati batas memakai channel anggaran', () async {
    await service.showBudgetWarning(
      categoryId: 'cat-makanan',
      categoryName: 'Makanan',
      percentage: 87.5,
      isOverBudget: false,
    );

    expect(plugin.shown, hasLength(1));
    final notification = plugin.shown.single;
    expect(notification.title, NotificationStrings.budgetNearTitle);
    expect(
      notification.body,
      NotificationStrings.budgetNearBody('Makanan', '87.5'),
    );
    expect(notification.payload, 'navigate:budget');
    // ID peringatan memakai rentang 1000–1999.
    expect(notification.id, inInclusiveRange(1000, 1999));

    final details = notification.details!;
    expect(details.channelId, 'fintrack_budget');
    expect(details.channelName, NotificationStrings.channelBudget);
    expect(details.importance, Importance.defaultImportance);
    expect(details.priority, Priority.defaultPriority);
    expect(details.color, const Color(0xFFF59E0B));
    expect(details.icon, '@mipmap/ic_launcher');
    expect(details.autoCancel, isTrue);
  });

  test('showBudgetWarning melewati batas memakai ID dan warna berbeda',
      () async {
    await service.showBudgetWarning(
      categoryId: 'cat-transportasi',
      categoryName: 'Transportasi',
      percentage: 112.4,
      isOverBudget: true,
    );

    final notification = plugin.shown.single;
    expect(notification.title, NotificationStrings.budgetOverTitle);
    expect(
      notification.body,
      NotificationStrings.budgetOverBody('Transportasi', '112.4'),
    );
    // ID pelanggaran memakai rentang 2000–2999.
    expect(notification.id, inInclusiveRange(2000, 2999));

    final details = notification.details!;
    expect(details.importance, Importance.high);
    expect(details.priority, Priority.high);
    expect(details.color, const Color(0xFFEF4444));
  });

  test('showBudgetWarning menginisialisasi plugin bila belum siap', () async {
    expect(plugin.initializeCalls, 0);

    await service.showBudgetWarning(
      categoryId: 'cat-belanja',
      categoryName: 'Belanja',
      percentage: 50,
      isOverBudget: false,
    );

    expect(plugin.initializeCalls, 1);
    expect(plugin.shown, hasLength(1));
  });

  test('requestPermissionOnce hanya bertanya sekali', () async {
    plugin.permissionResult = true;

    expect(await service.requestPermissionOnce(), isTrue);
    expect(plugin.permissionCalls, 1);

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('notif_permission_asked'), isTrue);

    // Panggilan kedua tidak menyentuh plugin lagi.
    plugin.permissionResult = true;
    expect(await service.requestPermissionOnce(), isFalse);
    expect(plugin.permissionCalls, 1);
  });

  test('requestPermission mengembalikan false bila izin tidak diberikan',
      () async {
    plugin.permissionResult = null;
    expect(await service.requestPermission(), isFalse);

    plugin.permissionResult = true;
    expect(await service.requestPermission(), isTrue);
  });

  test('platform tanpa dialog izin tidak menandai "sudah ditanya"', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    plugin.permissionResult = true;

    // Tidak ada implementasi iOS di test ini, jadi izin tidak diminta dan
    // anggapan "diizinkan" dipakai.
    expect(await service.requestPermission(), isTrue);
    expect(plugin.permissionCalls, 0);

    // Sebelumnya flag tetap diset walau dialog tidak pernah tampil, sehingga
    // permintaan izin tidak akan pernah terjadi lagi (bug iOS).
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('notif_permission_asked'), isNull);

    // Panggilan berikutnya masih boleh mencoba (belum ada dialog yang tampil).
    expect(await service.requestPermissionOnce(), isTrue);
  });

  test('callback notifikasi dari plugin bisa dipanggil tanpa error', () async {
    await service.initialize();

    const response = NotificationResponse(
      notificationResponseType: NotificationResponseType.selectedNotification,
      id: 7,
    );

    expect(plugin.onResponse, isNotNull);
    expect(plugin.onBackgroundResponse, isNotNull);
    expect(() => plugin.onResponse!(response), returnsNormally);
    expect(() => plugin.onBackgroundResponse!(response), returnsNormally);
  });

  test('kategori bernama sama tetap dapat ID notifikasi berbeda', () async {
    // Audit E17: ID dulu dari `categoryName.hashCode`, jadi dua kategori
    // bernama sama saling menimpa notifikasinya.
    await service.showBudgetWarning(
      categoryId: 'cat-a',
      categoryName: 'Makanan',
      percentage: 90,
      isOverBudget: false,
    );
    await service.showBudgetWarning(
      categoryId: 'cat-b',
      categoryName: 'Makanan',
      percentage: 90,
      isOverBudget: false,
    );

    expect(plugin.shown, hasLength(2));
    expect(plugin.shown[0].id, isNot(plugin.shown[1].id));
  });

  test('ID notifikasi stabil untuk kategori yang sama', () async {
    for (var i = 0; i < 2; i++) {
      await service.showBudgetWarning(
        categoryId: 'cat-stabil',
        categoryName: 'Makanan',
        percentage: 90,
        isOverBudget: true,
      );
    }

    expect(plugin.shown, hasLength(2));
    expect(plugin.shown[0].id, plugin.shown[1].id);
  });

  group('payload deep link', () {
    test('tap notifikasi meneruskan payload ke listener', () async {
      await service.initialize();
      final received = <String>[];
      final subscription = service.payloads.listen(received.add);
      addTearDown(subscription.cancel);

      plugin.onResponse!(
        const NotificationResponse(
          notificationResponseType:
              NotificationResponseType.selectedNotification,
          id: 3,
          payload: NotificationService.payloadNavigateBudget,
        ),
      );
      await Future<void>.delayed(Duration.zero);

      expect(received, [NotificationService.payloadNavigateBudget]);
    });

    test('payload kosong tidak diteruskan ke listener', () async {
      await service.initialize();
      final received = <String>[];
      final subscription = service.payloads.listen(received.add);
      addTearDown(subscription.cancel);

      service.handlePayload(null);
      service.handlePayload('');
      await Future<void>.delayed(Duration.zero);

      expect(received, isEmpty);
    });
  });
}
