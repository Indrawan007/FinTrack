import 'package:fintrack/data/database/daos/budget_dao.dart';
import 'package:fintrack/data/models/budget_model.dart';
import 'package:fintrack/domain/repositories/budget_repository.dart';

import '../../domain/entities/budget_entity.dart';

/// Implementasi konkret dari [BudgetRepository].
///
/// Menggunakan [BudgetDao] untuk operasi database
/// dan menangani konversi antara Model dan Entity.
class BudgetRepositoryImpl implements BudgetRepository {
  final BudgetDao _dao;

  BudgetRepositoryImpl(this._dao);

  @override
  Future<List<BudgetEntity>> getActiveBudgets() async {
    // ✅ FIX: Panggil getActiveAll() bukan getByPeriod()
    final models = await _dao.getActiveAll();
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<BudgetEntity>> getBudgetsInRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final models = await _dao.getByDateRange(
      startDate: startDate,
      endDate: endDate,
    );
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<List<BudgetEntity>> getExpiredBudgets() async {
    final models = await _dao.getExpiredBudgets();
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<BudgetEntity?> getBudgetById(String id) async {
    final model = await _dao.getById(id);
    return model?.toEntity();
  }

  @override
  Future<void> addBudget(BudgetEntity budget) async {
    final model = BudgetModel.fromEntity(budget);
    await _dao.insert(model);
  }

  @override
  Future<void> updateBudget(BudgetEntity budget) async {
    final model = BudgetModel.fromEntity(budget);
    await _dao.update(model);
  }

  @override
  Future<void> deleteBudget(String id) async {
    await _dao.delete(id);
  }

  @override
  Future<void> archiveBudget(String id) async {
    await _dao.archive(id);
  }
}
