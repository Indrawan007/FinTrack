import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/database/daos/category_dao.dart';
import 'package:fintrack/data/database/daos/transaction_dao.dart';
import 'package:fintrack/data/repositories/category_repository_impl.dart';
import 'package:fintrack/data/repositories/transaction_repository_impl.dart';
import 'package:fintrack/domain/repositories/category_repository.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:fintrack/domain/usecases/delete_transaction.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:fintrack/domain/usecases/manage_category.dart';
import 'package:get_it/get_it.dart';

import '../../domain/usecases/get_transaction.dart';
import '../../presentation/cubits/category/category_cubit.dart';
import '../../presentation/cubits/summary/summary_cubit.dart';
import '../../presentation/cubits/transaction/transaction_cubit.dart';

/// Service Locator global menggunakan GetIt.
final sl = GetIt.instance;

/// Mendaftarkan semua dependency ke service locator.
///
/// Urutan registrasi penting:
/// 1. External (Database)
/// 2. DAOs
/// 3. Repositories
/// 4. Use Cases
/// 5. Cubits (State Management)
Future<void> initDependencies() async {
  // ===== External =====
  sl.registerLazySingleton<AppDatabase>(() => AppDatabase());

  // ===== DAOs =====
  sl.registerLazySingleton<CategoryDao>(() => CategoryDao(sl()));
  sl.registerLazySingleton<TransactionDao>(() => TransactionDao(sl()));

  // ===== Repositories =====
  sl.registerLazySingleton<CategoryRepository>(
    () => CategoryRepositoryImpl(sl()),
  );
  sl.registerLazySingleton<TransactionRepository>(
    () => TransactionRepositoryImpl(sl()),
  );

  // ===== Use Cases =====
  sl.registerLazySingleton(() => GetTransactions(sl()));
  sl.registerLazySingleton(() => AddTransaction(sl()));
  sl.registerLazySingleton(() => DeleteTransaction(sl()));
  sl.registerLazySingleton(() => GetSummary(sl()));
  sl.registerLazySingleton(() => ManageCategory(sl()));

  // ===== Cubits =====
  // Factory: instance baru setiap kali diminta
  sl.registerFactory(() => TransactionCubit(
        getTransactions: sl(),
        addTransaction: sl(),
        deleteTransaction: sl(),
      ));
  sl.registerFactory(() => SummaryCubit(getSummary: sl()));
  sl.registerFactory(() => CategoryCubit(manageCategory: sl()));

  // ===== Initialize Default Data =====
  final manageCategory = sl<ManageCategory>();
  await manageCategory.insertDefaults();
}
