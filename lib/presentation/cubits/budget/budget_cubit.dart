import 'dart:async';

import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:fintrack/presentation/cubits/budget/budget_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/budget_entity.dart';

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
    } catch (e) {
      if (isClosed) return;
      emit(BudgetError('Gagal memuat anggaran: ${e.toString()}'));
    }
  }

  Future<void> reload() => loadBudgets();

  Future<void> saveBudget(BudgetEntity budget) async {
    try {
      await _manageBudget.saveBudget(budget);
      DataChangeNotifier().notify(DataChangeType.budgetChanged);
    } catch (e) {
      if (isClosed) return;
      emit(BudgetError('Gagal menyimpan anggaran: ${e.toString()}'));
    }
  }

  Future<void> deleteBudget(String id) async {
    try {
      await _manageBudget.deleteBudget(id);
      DataChangeNotifier().notify(DataChangeType.budgetChanged);
    } catch (e) {
      if (isClosed) return;
      emit(BudgetError('Gagal menghapus anggaran: ${e.toString()}'));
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
