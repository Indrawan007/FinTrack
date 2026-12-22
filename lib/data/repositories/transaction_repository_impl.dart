import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/data/database/daos/transaction_dao.dart';
import 'package:fintrack/data/models/transaction_model.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';

import '../../domain/entities/transaction_entity.dart';
import '../../domain/entities/transaction_totals.dart';

/// Implementasi konkret dari [TransactionRepository].
///
/// Bertugas sebagai jembatan antara domain layer (entities)
/// dan data layer (models + database).
///
/// Konversi dilakukan otomatis:
/// - Entity → Model saat write ke DB
/// - Model → Entity saat read dari DB
class TransactionRepositoryImpl implements TransactionRepository {
  final TransactionDao _dao;

  TransactionRepositoryImpl(this._dao);

  @override
  Future<List<TransactionEntity>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    int? limit,
    int? offset,
  }) async {
    // Konversi TransactionType enum ke String untuk query DB
    final typeStr = _typeToString(type);

    final models = await _dao.getAll(
      startDate: startDate?.toIso8601String(),
      endDate: endDate?.toIso8601String(),
      type: typeStr,
      limit: limit,
      offset: offset,
    );

    return models.map((model) => model.toEntity()).toList();
  }

  @override
  Future<void> addTransaction(TransactionEntity transaction) async {
    final model = TransactionModel.fromEntity(transaction);
    await _dao.insert(model);
  }

  @override
  Future<void> updateTransaction(TransactionEntity transaction) async {
    final model = TransactionModel.fromEntity(transaction);
    await _dao.update(model);
  }

  @override
  Future<void> deleteTransaction(String id) async {
    await _dao.delete(id);
  }

  @override
  Future<int> getTotalIncome({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return _dao.getTotal(
      type: 'income',
      startDate: startDate.toIso8601String(),
      endDate: endDate.toIso8601String(),
    );
  }

  @override
  Future<TransactionTotals> getTotals({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return _dao.getTotals(
      startDate: startDate.toIso8601String(),
      endDate: endDate.toIso8601String(),
    );
  }

  @override
  Future<int> getTotalExpense({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return _dao.getTotal(
      type: 'expense',
      startDate: startDate.toIso8601String(),
      endDate: endDate.toIso8601String(),
    );
  }

  @override
  Future<Map<String, TransactionTotals>> getTotalsByCategory({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return _dao.getTotalsByCategory(
      startDate: startDate.toIso8601String(),
      endDate: endDate.toIso8601String(),
    );
  }

  @override
  Future<Map<DateTime, TransactionTotals>> getTotalsByDay({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final raw = await _dao.getTotalsByDay(
      startDate: startDate.toIso8601String(),
      endDate: endDate.toIso8601String(),
    );

    final result = <DateTime, TransactionTotals>{};
    raw.forEach((bucket, totals) {
      final day = DateTime.tryParse(bucket);
      if (day != null) result[day] = totals;
    });
    return result;
  }

  @override
  Future<Map<DateTime, TransactionTotals>> getTotalsByMonth({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final raw = await _dao.getTotalsByMonth(
      startDate: startDate.toIso8601String(),
      endDate: endDate.toIso8601String(),
    );

    final result = <DateTime, TransactionTotals>{};
    raw.forEach((bucket, totals) {
      // Bucket berformat `YYYY-MM` → jadikan tanggal 1 bulan tersebut.
      final month = DateTime.tryParse('$bucket-01');
      if (month != null) result[month] = totals;
    });
    return result;
  }

  @override
  Future<List<CategoryDailyExpense>> getExpenseByCategoryPerDay({
    required DateTime startDate,
    required DateTime endDate,
  }) {
    return _dao.getExpenseByCategoryPerDay(
      startDate: startDate.toIso8601String(),
      endDate: endDate.toIso8601String(),
    );
  }

  // ============================================================
  // PRIVATE HELPERS
  // ============================================================

  /// Konversi [TransactionType] enum ke String untuk query DB.
  String? _typeToString(TransactionType? type) {
    switch (type) {
      case TransactionType.income:
        return 'income';
      case TransactionType.expense:
        return 'expense';
      case null:
        return null;
    }
  }
}
