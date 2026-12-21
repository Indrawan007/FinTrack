import 'package:fintrack/domain/repositories/budget_repository.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';

import '../entities/budget_entity.dart';

class ManageBudget {
  final BudgetRepository _budgetRepo;
  final TransactionRepository _transactionRepo;

  ManageBudget({
    required BudgetRepository budgetRepository,
    required TransactionRepository transactionRepository,
  })  : _budgetRepo = budgetRepository,
        _transactionRepo = transactionRepository;

  /// Ambil semua budget aktif dengan usage aktual.
  Future<List<BudgetEntity>> getActiveBudgetsWithUsage() async {
    final budgets = await _budgetRepo.getActiveBudgets();
    return _calculateUsage(budgets);
  }

  /// Hitung spent amount aktual per budget berdasarkan transaksi.
  Future<List<BudgetEntity>> _calculateUsage(
    List<BudgetEntity> budgets,
  ) async {
    final result = <BudgetEntity>[];

    for (final budget in budgets) {
      final expenseByCategory = await _transactionRepo.getExpenseByCategory(
        startDate: budget.startDate,
        endDate: budget.endDate,
      );

      final spent = expenseByCategory[budget.categoryName] ?? 0;
      result.add(budget.copyWith(spentAmount: spent));
    }

    return result;
  }

  /// Simpan/update budget dengan validasi.
  Future<void> saveBudget(BudgetEntity budget) async {
    if (budget.limitAmount <= 0) {
      throw ArgumentError('Limit anggaran harus lebih dari 0');
    }
    if (budget.endDate.isBefore(budget.startDate)) {
      throw ArgumentError('Tanggal akhir harus setelah tanggal mulai');
    }

    final existing = await _budgetRepo.getBudgetById(budget.id);
    if (existing != null) {
      await _budgetRepo.updateBudget(budget);
    } else {
      await _budgetRepo.addBudget(budget);
    }
  }

  Future<void> deleteBudget(String id) => _budgetRepo.deleteBudget(id);

  Future<void> archiveBudget(String id) => _budgetRepo.archiveBudget(id);

  /// Cek & archive budget yang sudah expired.
  ///
  /// Return: list budget yang baru saja di-archive
  /// (untuk ditampilkan summary/motivational message).
  Future<List<BudgetEntity>> cleanupExpiredBudgets() async {
    final expired = await _budgetRepo.getExpiredBudgets();
    final withUsage = await _calculateUsage(expired);

    // Archive semua budget yang expired
    for (final budget in expired) {
      await _budgetRepo.archiveBudget(budget.id);
    }

    return withUsage;
  }
}
