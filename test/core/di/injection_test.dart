import 'dart:io';

import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/backup_service.dart';
import 'package:fintrack/core/services/budget_notifier_service.dart';
import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/core/services/export_service.dart';
import 'package:fintrack/core/services/preference_service.dart';
import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/repositories/budget_repository_impl.dart';
import 'package:fintrack/data/repositories/category_repository_impl.dart';
import 'package:fintrack/data/repositories/transaction_repository_impl.dart';
import 'package:fintrack/domain/repositories/budget_repository.dart';
import 'package:fintrack/domain/repositories/category_repository.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:fintrack/domain/usecases/delete_transaction.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:fintrack/domain/usecases/get_transaction.dart';
import 'package:fintrack/domain/usecases/get_trend.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:fintrack/domain/usecases/manage_category.dart';
import 'package:fintrack/domain/usecases/update_transaction.dart';
import 'package:fintrack/presentation/cubits/budget/budget_cubit.dart';
import 'package:fintrack/presentation/cubits/summary/summary_cubit.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/cubits/trend/trend_cubit.dart';
import 'package:fintrack/presentation/navigation/tab_navigation_controller.dart';
import 'package:fintrack/presentation/theme/theme_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Menjalankan `initDependencies()` sungguhan lalu memeriksa hasil
/// registrasinya.
///
/// DI adalah titik yang tidak tersentuh test sebelumnya (2% coverage):
/// salah tipe registrasi (singleton vs factory) atau lupa mendaftarkan
/// usecase baru baru ketahuan saat aplikasi dibuka di device.
void main() {
  late Directory dbDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    // File database khusus isolate ini supaya tidak bertabrakan dengan test
    // DAO/repository yang berjalan paralel.
    dbDir = await Directory.systemTemp.createTemp('fintrack_di_test');
    AppDatabase.overrideDatabasePath(p.join(dbDir.path, 'fintrack_di.db'));
  });

  tearDownAll(() async {
    await AppDatabase().close();
    if (dbDir.existsSync()) await dbDir.delete(recursive: true);
  });

  setUp(() async {
    await sl.reset();
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() async {
    await sl.reset();
  });

  test('registrasi repository memakai implementasi konkretnya', () async {
    await initDependencies();

    expect(sl<CategoryRepository>(), isA<CategoryRepositoryImpl>());
    expect(sl<TransactionRepository>(), isA<TransactionRepositoryImpl>());
    expect(sl<BudgetRepository>(), isA<BudgetRepositoryImpl>());
  });

  test('seluruh usecase dan service bisa di-resolve', () async {
    await initDependencies();

    expect(sl<GetTransactions>(), isNotNull);
    expect(sl<AddTransaction>(), isNotNull);
    expect(sl<UpdateTransaction>(), isNotNull);
    expect(sl<DeleteTransaction>(), isNotNull);
    expect(sl<GetSummary>(), isNotNull);
    expect(sl<GetTrend>(), isNotNull);
    expect(sl<ManageCategory>(), isNotNull);
    expect(sl<ManageBudget>(), isNotNull);

    expect(sl<PreferenceService>(), isNotNull);
    expect(sl<ExportService>(), isNotNull);
    expect(sl<BackupService>(), isNotNull);
    expect(sl<BudgetNotifierService>(), isNotNull);
    expect(sl<SharedPreferences>(), isNotNull);
    expect(sl<TabNavigationController>(), isNotNull);
  });

  test('kategori bawaan TIDAK ditulis sebelum UI tampil', () async {
    // Mulai dari database kosong: file DB dipakai bersama oleh test di berkas
    // ini, dan test seed di bawah mengisinya.
    await AppDatabase().close();
    await AppDatabase().deleteDatabase();

    await initDependencies();

    // Menulis 13 baris di jalur startup berarti splash menunggu I/O di setiap
    // cold start (audit E19); seed dipindah ke seedDefaultCategories().
    expect(await sl<ManageCategory>().getAll(), isEmpty);
  });

  test('seedDefaultCategories mengisi 13 kategori bawaan', () async {
    await initDependencies();

    await seedDefaultCategories();

    expect(await sl<ManageCategory>().getAll(), hasLength(13));
  });

  test('seedDefaultCategories memberi tahu cubit kategori', () async {
    await initDependencies();
    final events = <DataChangeType>[];
    final subscription = DataChangeNotifier().stream.listen(events.add);
    addTearDown(subscription.cancel);

    await seedDefaultCategories();
    // `notify` menyampaikan event secara asinkron ke listener broadcast.
    await Future<void>.delayed(Duration.zero);

    expect(events, [DataChangeType.categoryChanged]);
  });

  test('seedDefaultCategories aman dipanggil berulang', () async {
    await initDependencies();

    await seedDefaultCategories();
    await seedDefaultCategories();

    expect(await sl<ManageCategory>().getAll(), hasLength(13));
  });

  test('cubit data didaftarkan sebagai factory (instance terpisah)', () async {
    await initDependencies();

    final first = sl<TransactionCubit>();
    final second = sl<TransactionCubit>();
    addTearDown(() async {
      await first.close();
      await second.close();
    });

    expect(
      identical(first, second),
      isFalse,
      reason: 'state antar halaman tidak boleh tercampur',
    );

    final summary = sl<SummaryCubit>();
    final summary2 = sl<SummaryCubit>();
    addTearDown(() async {
      await summary.close();
      await summary2.close();
    });
    expect(identical(summary, summary2), isFalse);

    final trend = sl<TrendCubit>();
    final trend2 = sl<TrendCubit>();
    addTearDown(() async {
      await trend.close();
      await trend2.close();
    });
    expect(identical(trend, trend2), isFalse);

    final budget = sl<BudgetCubit>();
    final budget2 = sl<BudgetCubit>();
    addTearDown(() async {
      await budget.close();
      await budget2.close();
    });
    expect(identical(budget, budget2), isFalse);
  });

  test('ThemeCubit tetap singleton', () async {
    await initDependencies();

    expect(identical(sl<ThemeCubit>(), sl<ThemeCubit>()), isTrue);
  });
}
