import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:fintrack/presentation/cubits/budget/budget_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entites/budget_entity.dart';

/// Cubit untuk mengelola state budget/anggaran.
class BudgetCubit extends Cubit<BudgetState> {
  final ManageBudget _manageBudget;

  BudgetCubit({required ManageBudget manageBudget})
      : _manageBudget = manageBudget,
        super(const BudgetInitial());

  /// Memuat budget beserta penggunaan aktual untuk periode tertentu.
  Future<void> loadBudgets({
    int? month,
    int? year,
  }) async {
    emit(const BudgetLoading());

    try {
      final now = DateTime.now();
      final budgets = await _manageBudget.getBudgetsWithUsage(
        month: month ?? now.month,
        year: year ?? now.year,
      );
      emit(BudgetLoaded(budgets));
    } catch (e) {
      emit(BudgetError('Gagal memuat anggaran: ${e.toString()}'));
    }
  }

  /// Menyimpan atau memperbarui budget.
  Future<void> saveBudget(BudgetEntity budget) async {
    try {
      await _manageBudget.saveBudget(budget);
      await loadBudgets(month: budget.month, year: budget.year);
    } catch (e) {
      emit(BudgetError('Gagal menyimpan anggaran: ${e.toString()}'));
    }
  }

  /// Menghapus budget.
  Future<void> deleteBudget(String id, {int? month, int? year}) async {
    try {
      await _manageBudget.deleteBudget(id);
      await loadBudgets(month: month, year: year);
    } catch (e) {
      emit(BudgetError('Gagal menghapus anggaran: ${e.toString()}'));
    }
  }
}
