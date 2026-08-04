import 'package:fintrack/domain/repositories/budget_repository.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';

import '../entites/budget_entity.dart';

/// Use case untuk mengelola budget/anggaran per kategori.
///
/// Menggabungkan data budget dengan data transaksi aktual
/// untuk menghitung penggunaan anggaran secara real-time.
class ManageBudget {
  final BudgetRepository _budgetRepo;
  final TransactionRepository _transactionRepo;

  ManageBudget({
    required BudgetRepository budgetRepository,
    required TransactionRepository transactionRepository,
  })  : _budgetRepo = budgetRepository,
        _transactionRepo = transactionRepository;

  /// Mengambil semua budget beserta penggunaan aktualnya.
  ///
  /// Menghitung [spentAmount] dari data transaksi nyata
  /// untuk periode yang diminta.
  Future<List<BudgetEntity>> getBudgetsWithUsage({
    required int month,
    required int year,
  }) async {
    // Ambil semua budget
    final budgets = await _budgetRepo.getBudgets(month: month, year: year);

    // Hitung pengeluaran aktual per kategori
    final startDate = DateTime(year, month, 1);
    final endDate = DateTime(year, month + 1, 0, 23, 59, 59);

    final expenseByCategory = await _transactionRepo.getExpenseByCategory(
      startDate: startDate,
      endDate: endDate,
    );

    // Mapping: nama kategori → amount
    // Gabungkan budget dengan data aktual
    return budgets.map((budget) {
      final spent = expenseByCategory[budget.categoryName] ?? 0;
      return budget.copyWith(spentAmount: spent);
    }).toList();
  }

  /// Menyimpan atau memperbarui budget.
  Future<void> saveBudget(BudgetEntity budget) async {
    if (budget.limitAmount <= 0) {
      throw ArgumentError('Limit anggaran harus lebih dari 0');
    }

    final existing = await _budgetRepo.getBudgetByCategory(
      categoryId: budget.categoryId,
      month: budget.month,
      year: budget.year,
    );

    if (existing != null) {
      await _budgetRepo.updateBudget(budget.copyWith(id: existing.id));
    } else {
      await _budgetRepo.addBudget(budget);
    }
  }

  /// Menghapus budget.
  Future<void> deleteBudget(String id) {
    return _budgetRepo.deleteBudget(id);
  }
}
