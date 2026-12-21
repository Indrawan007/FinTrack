import '../entities/budget_entity.dart';

abstract class BudgetRepository {
  /// Ambil semua budget yang belum diarsipkan.
  Future<List<BudgetEntity>> getActiveBudgets();

  /// Ambil budget yang aktif pada periode tertentu.
  Future<List<BudgetEntity>> getBudgetsInRange({
    required DateTime startDate,
    required DateTime endDate,
  });

  /// Ambil budget yang sudah lewat endDate.
  Future<List<BudgetEntity>> getExpiredBudgets();

  Future<BudgetEntity?> getBudgetById(String id);
  Future<void> addBudget(BudgetEntity budget);
  Future<void> updateBudget(BudgetEntity budget);
  Future<void> deleteBudget(String id);

  /// Archive budget (soft delete).
  Future<void> archiveBudget(String id);
}
