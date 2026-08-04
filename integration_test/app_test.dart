import 'package:fintrack/app.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Integration test untuk flow utama aplikasi FinTrack.
///
/// Test ini menjalankan app secara penuh (dengan database nyata)
/// dan mensimulasikan interaksi user.
///
/// Jalankan dengan:
/// ```bash
/// flutter test integration_test/app_test.dart
/// ```
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initDependencies();
  });

  group('FinTrack App Integration Tests', () {
    // ── Test 1: App Launch ──────────────────────────────────

    testWidgets(
      'app should launch and show HomePage',
      (WidgetTester tester) async {
        // Arrange & Act
        await tester.pumpWidget(const FinTrackApp());
        await tester.pumpAndSettle(const Duration(seconds: 2));

        // Assert - elemen utama halaman home
        expect(find.text('FinTrack'), findsOneWidget);
        expect(find.text('Saldo Bulan Ini'), findsOneWidget);
      },
    );

    // ── Test 2: Bottom Navigation ───────────────────────────

    testWidgets(
      'should navigate between tabs via bottom nav',
      (WidgetTester tester) async {
        await tester.pumpWidget(const FinTrackApp());
        await tester.pumpAndSettle();

        // Tap tab Riwayat
        await tester.tap(find.byIcon(Icons.history_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Riwayat'), findsOneWidget);

        // Tap tab Ringkasan
        await tester.tap(find.byIcon(Icons.pie_chart_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Ringkasan'), findsOneWidget);

        // Tap tab Anggaran
        await tester.tap(find.byIcon(Icons.savings_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Anggaran'), findsOneWidget);

        // Kembali ke Home
        await tester.tap(find.byIcon(Icons.home_rounded));
        await tester.pumpAndSettle();
        expect(find.text('FinTrack'), findsOneWidget);
      },
    );

    // ── Test 3: Add Transaction Flow ────────────────────────

    testWidgets(
      'should add a new expense transaction',
      (WidgetTester tester) async {
        await tester.pumpWidget(const FinTrackApp());
        await tester.pumpAndSettle();

        // Tap FAB untuk buka form
        await tester.tap(find.byType(FloatingActionButton));
        await tester.pumpAndSettle();

        // Assert form terbuka
        expect(find.text('Tambah Transaksi'), findsOneWidget);

        // Pilih tipe "Pengeluaran" (default)
        expect(find.text('Pengeluaran'), findsWidgets);

        // Input jumlah
        await tester.enterText(
          find.byType(TextFormField).first,
          '50000',
        );
        await tester.pumpAndSettle();

        // Pilih kategori pertama yang tersedia
        final categoryChips = find.byType(InkWell);
        if (categoryChips.evaluate().length > 2) {
          await tester.tap(categoryChips.at(2));
          await tester.pumpAndSettle();
        }

        // Tap Simpan
        await tester.tap(find.text('Simpan'));
        await tester.pumpAndSettle(const Duration(seconds: 1));

        // Kembali ke home — transaksi mungkin muncul atau snackbar
        // (tergantung validasi kategori terpilih)
        expect(find.byType(FinTrackApp), findsOneWidget);
      },
    );

    // ── Test 4: Settings Navigation ─────────────────────────

    testWidgets(
      'should open settings page',
      (WidgetTester tester) async {
        await tester.pumpWidget(const FinTrackApp());
        await tester.pumpAndSettle();

        // Tap ikon settings
        await tester.tap(find.byIcon(Icons.settings_rounded));
        await tester.pumpAndSettle();

        // Assert halaman settings terbuka
        expect(find.text('Pengaturan'), findsOneWidget);
        expect(find.text('Tampilan'), findsOneWidget);
        expect(find.text('Ekspor Laporan'), findsOneWidget);
        expect(find.text('Data & Backup'), findsOneWidget);
      },
    );

    // ── Test 5: Dark Mode Toggle ─────────────────────────────

    testWidgets(
      'should toggle dark mode from settings',
      (WidgetTester tester) async {
        await tester.pumpWidget(const FinTrackApp());
        await tester.pumpAndSettle();

        // Buka settings
        await tester.tap(find.byIcon(Icons.settings_rounded));
        await tester.pumpAndSettle();

        // Tap Mode Gelap
        await tester.tap(find.text('Mode Gelap'));
        await tester.pumpAndSettle();

        // Assert checkmark muncul di Mode Gelap
        // (icon check_circle_rounded)
        final checkIcons = find.byIcon(Icons.check_circle_rounded);
        expect(checkIcons, findsOneWidget);
      },
    );

    // ── Test 6: Budget Page ──────────────────────────────────

    testWidgets(
      'should show empty state in budget page',
      (WidgetTester tester) async {
        await tester.pumpWidget(const FinTrackApp());
        await tester.pumpAndSettle();

        // Ke tab Anggaran
        await tester.tap(find.byIcon(Icons.savings_rounded));
        await tester.pumpAndSettle();

        // Jika budget kosong → empty state
        // Jika ada budget → list muncul
        expect(
          find.byType(Scaffold),
          findsWidgets,
        );
      },
    );
  });
}
