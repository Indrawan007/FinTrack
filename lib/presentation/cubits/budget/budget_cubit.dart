import 'dart:async';

import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:fintrack/presentation/cubits/budget/budget_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/budget_entity.dart';
import '../../../domain/entities/category_entity.dart';

class BudgetCubit extends Cubit<BudgetState> {
  final ManageBudget _manageBudget;

  StreamSubscription<DataChangeType>? _dataChangeSubscription;

  BudgetCubit({required ManageBudget manageBudget})
      : _manageBudget = manageBudget,
        super(const BudgetInitial()) {
    _dataChangeSubscription = DataChangeNotifier().stream.listen(_onDataChange);
  }

  void _onDataChange(DataChangeType type) {
    if (isClosed) return;
    if (type == DataChangeType.transactionAdded ||
        type == DataChangeType.transactionDeleted ||
        type == DataChangeType.transactionUpdated ||
        type == DataChangeType.budgetChanged) {
      reload();
    }
  }

  /// Muat semua budget aktif.
  Future<void> loadBudgets() async {
    if (isClosed) return;
    emit(const BudgetLoading());

    try {
      // ✅ Cleanup budget expired dulu & dapatkan summary
      final expiredBudgets = await _manageBudget.cleanupExpiredBudgets();

      // Muat budget aktif yang tersisa
      final budgets = await _manageBudget.getActiveBudgetsWithUsage();

      if (isClosed) return;
      emit(BudgetLoaded(
        budgets: budgets,
        recentlyExpired: expiredBudgets,
      ));
    } catch (e, stackTrace) {
      AppLogger.error(
        ErrorStrings.loadBudget,
        error: e,
        stackTrace: stackTrace,
        name: 'BudgetCubit',
      );
      if (isClosed) return;
      emit(BudgetError(ErrorStrings.withDetail(ErrorStrings.loadBudget, e)));
    }
  }

  Future<void> reload() => loadBudgets();

  /// Simpan anggaran baru (jika [existing] null) atau perbarui yang ada.
  ///
  /// Mengembalikan `true` jika berhasil disimpan, sehingga UI bisa
  /// menampilkan pesan sukses/gagal yang akurat.
  Future<bool> submitBudget({
    BudgetEntity? existing,
    CategoryEntity? category,
    required int limitAmount,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    try {
      if (existing != null) {
        await _manageBudget.updateBudget(
          existing,
          limitAmount: limitAmount,
          startDate: startDate,
          endDate: endDate,
        );
      } else {
        if (category == null) {
          throw ArgumentError(ErrorStrings.categoryRequiredForNewBudget);
        }

        await _manageBudget.createBudget(
          categoryId: category.id,
          categoryName: category.name,
          limitAmount: limitAmount,
          startDate: startDate,
          endDate: endDate,
        );
      }

      DataChangeNotifier().notify(DataChangeType.budgetChanged);
      return true;
    } catch (e, stackTrace) {
      AppLogger.error(
        ErrorStrings.saveBudget,
        error: e,
        stackTrace: stackTrace,
        name: 'BudgetCubit',
      );
      if (!isClosed) {
        emit(BudgetError(ErrorStrings.withDetail(ErrorStrings.saveBudget, e)));
      }
      return false;
    }
  }

  Future<void> deleteBudget(String id) async {
    try {
      await _manageBudget.deleteBudget(id);
      DataChangeNotifier().notify(DataChangeType.budgetChanged);
    } catch (e, stackTrace) {
      AppLogger.error(
        ErrorStrings.deleteBudget,
        error: e,
        stackTrace: stackTrace,
        name: 'BudgetCubit',
      );
      if (isClosed) return;
      emit(BudgetError(ErrorStrings.withDetail(ErrorStrings.deleteBudget, e)));
    }
  }

  /// Dismiss summary message yang sudah dibaca user.
  void dismissExpiredSummary() {
    if (state is BudgetLoaded) {
      final current = state as BudgetLoaded;
      emit(current.copyWith(recentlyExpired: []));
    }
  }

  @override
  Future<void> close() {
    _dataChangeSubscription?.cancel();
    return super.close();
  }
}
