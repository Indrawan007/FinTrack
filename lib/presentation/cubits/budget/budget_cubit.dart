import 'dart:async';

import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:fintrack/presentation/cubits/budget/budget_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entites/budget_entity.dart';

class BudgetCubit extends Cubit<BudgetState> {
  final ManageBudget _manageBudget;

  StreamSubscription<DataChangeType>? _dataChangeSubscription;

  int? _lastMonth;
  int? _lastYear;

  BudgetCubit({required ManageBudget manageBudget})
      : _manageBudget = manageBudget,
        super(const BudgetInitial()) {
    // ✅ Listen perubahan data
    _dataChangeSubscription = DataChangeNotifier().stream.listen(_onDataChange);
  }

  void _onDataChange(DataChangeType type) {
    // Refresh budget saat transaksi berubah (untuk update spentAmount)
    if (type == DataChangeType.transactionAdded ||
        type == DataChangeType.transactionDeleted ||
        type == DataChangeType.transactionUpdated ||
        type == DataChangeType.budgetChanged) {
      reload();
    }
  }

  /// Memuat budget beserta penggunaan aktual.
  Future<void> loadBudgets({int? month, int? year}) async {
    emit(const BudgetLoading());

    try {
      final now = DateTime.now();
      final m = month ?? now.month;
      final y = year ?? now.year;

      _lastMonth = m;
      _lastYear = y;

      final budgets = await _manageBudget.getBudgetsWithUsage(
        month: m,
        year: y,
      );
      emit(BudgetLoaded(budgets));
    } catch (e) {
      emit(BudgetError('Gagal memuat anggaran: ${e.toString()}'));
    }
  }

  /// Reload dengan filter terakhir.
  Future<void> reload() async {
    await loadBudgets(month: _lastMonth, year: _lastYear);
  }

  Future<void> saveBudget(BudgetEntity budget) async {
    try {
      await _manageBudget.saveBudget(budget);
      await reload();

      // ✅ Broadcast
      DataChangeNotifier().notify(DataChangeType.budgetChanged);
    } catch (e) {
      emit(BudgetError('Gagal menyimpan anggaran: ${e.toString()}'));
    }
  }

  Future<void> deleteBudget(String id, {int? month, int? year}) async {
    try {
      await _manageBudget.deleteBudget(id);
      await reload();

      DataChangeNotifier().notify(DataChangeType.budgetChanged);
    } catch (e) {
      emit(BudgetError('Gagal menghapus anggaran: ${e.toString()}'));
    }
  }

  @override
  Future<void> close() {
    _dataChangeSubscription?.cancel();
    return super.close();
  }
}
