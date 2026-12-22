import 'dart:async';

import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/backup_service.dart';
import 'package:fintrack/core/services/export_service.dart';
import 'package:fintrack/core/services/preference_service.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:fintrack/domain/entities/transaction_page.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:fintrack/domain/usecases/get_transaction.dart';
import 'package:fintrack/presentation/pages/settings/settings_page.dart';
import 'package:fintrack/presentation/theme/theme_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Pengintip `ExportService`: mencatat format apa yang diminta.
class _SpyExportService extends ExportService {
  final List<String> calls = [];
  FinancialSummary? lastSummary;
  List<TransactionEntity>? lastTransactions;
  String? lastPeriod;

  @override
  Future<void> exportToPdf({
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
    required String period,
  }) async {
    calls.add('pdf');
    lastTransactions = transactions;
    lastSummary = summary;
    lastPeriod = period;
  }

  @override
  Future<void> exportToExcel({
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
    required String period,
  }) async {
    calls.add('excel');
    lastTransactions = transactions;
    lastSummary = summary;
    lastPeriod = period;
  }
}

/// Pengintip `BackupService`: mengembalikan hasil siap pakai.
class _SpyBackupService extends BackupService {
  int createCalls = 0;
  int restoreCalls = 0;

  /// Bila diisi, `createBackup` ditahan sampai completer diselesaikan —
  /// dipakai untuk menguji tap ganda saat proses masih berjalan.
  Completer<void>? gate;

  @override
  Future<BackupResult> createBackup() async {
    createCalls++;
    final pending = gate;
    if (pending != null) await pending.future;
    return const BackupResult(success: true, message: 'Backup dibuat');
  }

  @override
  Future<BackupResult> restoreBackup() async {
    restoreCalls++;
    return const BackupResult(success: true, message: 'Restore selesai');
  }
}

/// Transaksi contoh untuk mengisi daftar ekspor.
TransactionEntity transaction({required String id}) {
  return TransactionEntity(
    id: id,
    amount: 10000,
    type: TransactionType.expense,
    categoryId: 'cat-food',
    categoryName: 'Makanan',
    note: '',
    date: DateTime(2026, 6, 1),
    createdAt: DateTime(2026, 6, 1),
  );
}

class _FakeGetTransactions implements GetTransactions {
  _FakeGetTransactions({this.transactions = const []});

  final List<TransactionEntity> transactions;

  @override
  Future<TransactionPage> call({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    int? limit,
    int? offset,
  }) async {
    return TransactionPage(transactions: transactions);
  }
}

class _FakeGetSummary implements GetSummary {
  @override
  Future<FinancialSummary> call({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    return const FinancialSummary(
      totalIncome: 0,
      totalExpense: 0,
      balance: 0,
      expenseByCategory: {},
    );
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  late _SpyExportService exportService;
  late _SpyBackupService backupService;
  late ThemeCubit themeCubit;

  setUp(() async {
    await sl.reset();
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    exportService = _SpyExportService();
    backupService = _SpyBackupService();
    themeCubit = ThemeCubit(PreferenceService(prefs));

    sl.registerSingleton<ExportService>(exportService);
    sl.registerSingleton<BackupService>(backupService);
    sl.registerSingleton<GetTransactions>(_FakeGetTransactions());
    sl.registerSingleton<GetSummary>(_FakeGetSummary());
  });

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(
      BlocProvider<ThemeCubit>.value(
        value: themeCubit,
        child: const MaterialApp(home: SettingsPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan seluruh bagian pengaturan', (tester) async {
    await pumpPage(tester);

    expect(find.text(AppStrings.titleSettings), findsOneWidget);

    // `SettingsSectionHeader` menampilkan judulnya dalam huruf besar, dan
    // `ListView` malas membangun item di bawah viewport. Jadi tiap bagian
    // digulir dulu, urut sesuai susunan halaman.
    final expectedInOrder = [
      AppStrings.settingsAppearance.toUpperCase(),
      AppStrings.settingsExport.toUpperCase(),
      AppStrings.exportPdf,
      AppStrings.exportExcel,
      AppStrings.settingsData.toUpperCase(),
      AppStrings.backupData,
      AppStrings.restoreData,
      AppStrings.settingsAbout.toUpperCase(),
    ];

    for (final text in expectedInOrder) {
      await tester.scrollUntilVisible(find.text(text), 200);
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('memilih tema gelap menyimpan pilihan ke PreferenceService',
      (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text(AppStrings.themeDark));
    await tester.pumpAndSettle();

    expect(themeCubit.state.themeMode, ThemeMode.dark);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('theme_mode'), 2);
  });

  testWidgets('menekan Ekspor PDF meminta periode lalu memanggil ExportService',
      (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text(AppStrings.exportPdf));
    await tester.pumpAndSettle();

    // Audit E9: user memilih bulan lebih dulu, tidak lagi dipaku ke bulan ini.
    expect(find.text(AppStrings.exportPeriodTitle), findsOneWidget);

    await tester.tap(find.text(AppStrings.export));
    await tester.pumpAndSettle();

    expect(exportService.calls, ['pdf']);
    expect(exportService.lastSummary, isNotNull);
    expect(exportService.lastTransactions, isEmpty);
    expect(
      exportService.lastPeriod,
      DateFormatter.formatMonthYear(DateTime.now()),
    );
  });

  testWidgets('Ekspor Excel memakai bulan yang dipilih user', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text(AppStrings.exportExcel));
    await tester.pumpAndSettle();

    // Buka dropdown lalu pilih bulan sebelumnya (bulan pertama = bulan ini).
    final now = DateTime.now();
    final previousMonth = DateTime(now.year, now.month - 1);
    await tester.tap(find.byType(DropdownButton<DateTime>));
    await tester.pumpAndSettle();
    await tester.tap(
      find.text(DateFormatter.formatMonthYear(previousMonth)).last,
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.export));
    await tester.pumpAndSettle();

    expect(exportService.calls, ['excel']);
    expect(
      exportService.lastPeriod,
      DateFormatter.formatMonthYear(previousMonth),
    );
  });

  testWidgets('membatalkan dialog periode tidak mengekspor apa pun',
      (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text(AppStrings.exportPdf));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.cancel));
    await tester.pumpAndSettle();

    expect(exportService.calls, isEmpty);
  });

  testWidgets('data melebihi batas baris tidak diekspor', (tester) async {
    final many = List<TransactionEntity>.generate(
      ExportService.maxTransactions + 1,
      (index) => transaction(id: 't$index'),
    );
    sl.unregister<GetTransactions>();
    sl.registerSingleton<GetTransactions>(
      _FakeGetTransactions(transactions: many),
    );

    await pumpPage(tester);

    await tester.tap(find.text(AppStrings.exportPdf));
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.export));
    await tester.pumpAndSettle();

    expect(exportService.calls, isEmpty);
    expect(
      find.text(
        AppStrings.exportTooManyRows(
          many.length,
          ExportService.maxTransactions,
        ),
      ),
      findsOneWidget,
    );
  });

  testWidgets('backup menampilkan hasil dari BackupService', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text(AppStrings.backupData));
    await tester.pumpAndSettle();

    expect(backupService.createCalls, 1);
    expect(find.text('Backup dibuat'), findsOneWidget);
  });

  testWidgets('tap ganda saat backup berjalan hanya memicu satu proses',
      (tester) async {
    await pumpPage(tester);

    backupService.gate = Completer<void>();

    await tester.tap(find.text(AppStrings.backupData));
    await tester.pump();
    await tester.tap(find.text(AppStrings.backupData));
    await tester.pump();

    expect(backupService.createCalls, 1, reason: 'tap kedua harus diabaikan');

    backupService.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Backup dibuat'), findsOneWidget);
  });

  testWidgets('restore meminta konfirmasi dulu; batal = tidak jalan',
      (tester) async {
    await pumpPage(tester);

    // Kartu Restore ada di bawah viewport, jadi digulir dulu (ListView malas
    // membangun item yang belum terlihat).
    await tester.scrollUntilVisible(find.text(AppStrings.restoreData), 200);
    await tester.tap(find.text(AppStrings.restoreData));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.restoreConfirmMessage), findsOneWidget);

    await tester.tap(find.text(AppStrings.cancel));
    await tester.pumpAndSettle();

    expect(backupService.restoreCalls, 0);
  });

  testWidgets('restore yang dikonfirmasi memunculkan dialog restart',
      (tester) async {
    await pumpPage(tester);

    await tester.scrollUntilVisible(find.text(AppStrings.restoreData), 200);
    await tester.tap(find.text(AppStrings.restoreData));
    await tester.pumpAndSettle();

    await tester.tap(find.text(AppStrings.restore));
    await tester.pumpAndSettle();

    expect(backupService.restoreCalls, 1);
    expect(find.text(AppStrings.restartRequired), findsOneWidget);
  });
}
