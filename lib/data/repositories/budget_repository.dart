import 'package:fintrack/data/database/daos/budget_dao.dart';
import 'package:fintrack/data/models/budget_model.dart';
import 'package:fintrack/domain/repositories/budget_repository.dart';

import '../../domain/entites/budget_entity.dart';

/// Implementasi konkret dari [BudgetRepository].
class BudgetRepositoryImpl implements BudgetRepository {
  final BudgetDao _dao;

  BudgetRepositoryImpl(this._dao);

  @override
  Future<List<BudgetEntity>> getBudgets({
    required int month,
    required int year,
  }) async {
    final models = await _dao.getByPeriod(month: month, year: year);
    return models.map((m) => m.toEntity()).toList();
  }

  @override
  Future<BudgetEntity?> getBudgetById(String id) async {
    final model = await _dao.getById(id);
    return model?.toEntity();
  }

  @override
  Future<BudgetEntity?> getBudgetByCategory({
    required String categoryId,
    required int month,
    required int year,
  }) async {
    final model = await _dao.getByCategory(
      categoryId: categoryId,
      month: month,
      year: year,
    );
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
}
