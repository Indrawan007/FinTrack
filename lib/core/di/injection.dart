import 'package:fintrack/core/services/backup_service.dart';
import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/core/services/export_service.dart';
import 'package:fintrack/core/services/preference_service.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/database/daos/budget_dao.dart';
import 'package:fintrack/data/database/daos/category_dao.dart';
import 'package:fintrack/data/database/daos/transaction_dao.dart';
import 'package:fintrack/data/repositories/category_repository_impl.dart';
import 'package:fintrack/data/repositories/transaction_repository_impl.dart';
import 'package:fintrack/domain/repositories/budget_repository.dart';
import 'package:fintrack/domain/repositories/category_repository.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:fintrack/domain/usecases/delete_transaction.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:fintrack/domain/usecases/get_trend.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:fintrack/domain/usecases/manage_category.dart';
import 'package:fintrack/domain/usecases/update_transaction.dart';
import 'package:fintrack/presentation/cubits/budget/budget_cubit.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:fintrack/presentation/cubits/summary/summary_cubit.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/cubits/trend/trend_cubit.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/repositories/budget_repository_impl.dart';
import '../../domain/usecases/get_transaction.dart';
import '../../presentation/navigation/tab_navigation_controller.dart';
import '../../presentation/theme/theme_cubit.dart';
import '../services/budget_notifier_service.dart';

/// Service Locator global.
final sl = GetIt.instance;

/// Inisialisasi semua dependency.
Future<void> initDependencies() async {
  // ===== External =====
  final sharedPrefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(sharedPrefs);
  sl.registerLazySingleton<AppDatabase>(() => AppDatabase());

  // ===== Services =====
  sl.registerLazySingleton<PreferenceService>(() => PreferenceService(sl()));
  sl.registerLazySingleton<ExportService>(() => ExportService());
  sl.registerLazySingleton<BackupService>(
    () => BackupService(
      // Restore butuh handle DB ditutup sebelum file diganti.
      closeDatabase: sl<AppDatabase>().close,
      // Backup dari skema lebih baru ditolak.
      expectedSchemaVersion: AppDatabase.schemaVersion,
    ),
  );

  // ===== DAOs =====
  sl.registerLazySingleton<CategoryDao>(() => CategoryDao(sl()));
  sl.registerLazySingleton<TransactionDao>(() => TransactionDao(sl()));
  sl.registerLazySingleton<BudgetDao>(() => BudgetDao(sl()));

  // ===== Repositories =====
  sl.registerLazySingleton<CategoryRepository>(
    () => CategoryRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<TransactionRepository>(
    () => TransactionRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<BudgetRepository>(
    () => BudgetRepositoryImpl(sl()),
  );

  // ===== Use Cases =====
  sl.registerLazySingleton(() => GetTransactions(sl()));
  sl.registerLazySingleton(() => AddTransaction(sl()));
  sl.registerLazySingleton(() => DeleteTransaction(sl()));
  sl.registerLazySingleton(() => UpdateTransaction(sl()));
  sl.registerLazySingleton(() => GetSummary(sl()));
  sl.registerLazySingleton(() => GetTrend(sl()));
  sl.registerLazySingleton(() => ManageCategory(sl()));
  sl.registerLazySingleton(() => ManageBudget(
        budgetRepository: sl(),
        transactionRepository: sl(),
      ));

  // ===== Cubits =====
  // ThemeCubit tetap singleton karena theme berlaku untuk seluruh app.
  sl.registerLazySingleton(() => ThemeCubit(sl()));

  // Pengendali tab Beranda: dipakai agar notifikasi anggaran bisa membuka
  // halaman Anggaran (payload `navigate:budget`).
  sl.registerLazySingleton<TabNavigationController>(
    () => TabNavigationController(),
  );

  // Cubit data didaftarkan sebagai FACTORY: setiap halaman mendapat
  // instance sendiri dan wajib menutupnya di `dispose()`.
  //
  // Kenapa bukan singleton?
  // - Singleton membuat state "nyangkut" antar halaman (filter tanggal
  //   di Riwayat bisa terbawa ke Beranda) dan listener tidak pernah
  //   dilepas sampai app mati.
  // - Sinkronisasi antar halaman ditangani DataChangeNotifier, jadi
  //   tidak perlu berbagi instance.
  sl.registerFactory(() => TransactionCubit(
        getTransactions: sl(),
        addTransaction: sl(),
        updateTransaction: sl(),
        deleteTransaction: sl(),
      ));

  sl.registerFactory(() => SummaryCubit(getSummary: sl()));
  sl.registerFactory(() => CategoryCubit(manageCategory: sl()));
  sl.registerFactory(() => BudgetCubit(manageBudget: sl()));
  sl.registerFactory(() => TrendCubit(getTrend: sl()));
  sl.registerLazySingleton<BudgetNotifierService>(
    () => BudgetNotifierService(),
  );
}

/// Isi kategori bawaan setelah UI tampil.
///
/// Dipisah dari [initDependencies] karena menulis ke database: 13 kategori
/// seharusnya tidak menahan splash di setiap cold start. `main` memanggilnya
/// tanpa `await` setelah `runApp`, dan karena `CategoryCubit` mendengarkan
/// [DataChangeNotifier], daftar kategori di layar menyegarkan diri sendiri
/// begitu seed selesai.
///
/// Aman dipanggil berkali-kali: `insertDefaultCategories` berhenti lebih awal
/// kalau tabel kategori sudah terisi.
Future<void> seedDefaultCategories() async {
  try {
    await sl<ManageCategory>().insertDefaults();
    DataChangeNotifier().notify(DataChangeType.categoryChanged);
  } catch (e, stackTrace) {
    AppLogger.error(
      'Gagal mengisi kategori bawaan',
      error: e,
      stackTrace: stackTrace,
      name: 'DI',
    );
  }
}
