import '../entites/budget_entity.dart';

/// Kontrak repository untuk operasi budget.
abstract class BudgetRepository {
  /// Mengambil semua budget untuk bulan dan tahun tertentu.
  Future<List<BudgetEntity>> getBudgets({
    required int month,
    required int year,
  });

  /// Mengambil budget berdasarkan [id].
  Future<BudgetEntity?> getBudgetById(String id);

  /// Mengambil budget untuk kategori & periode tertentu.
  Future<BudgetEntity?> getBudgetByCategory({
    required String categoryId,
    required int month,
    required int year,
  });

  /// Menyimpan budget baru.
  Future<void> addBudget(BudgetEntity budget);

  /// Memperbarui budget.
  Future<void> updateBudget(BudgetEntity budget);

  /// Menghapus budget berdasarkan [id].
  Future<void> deleteBudget(String id);
}
