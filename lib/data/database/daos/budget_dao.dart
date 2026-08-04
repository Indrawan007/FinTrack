import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/models/budget_model.dart';

class BudgetDao {
  final AppDatabase _appDatabase;

  BudgetDao(this._appDatabase);

  static const String _baseQuery = '''
    SELECT
      b.id,
      b.category_id,
      c.name as category_name,
      b.limit_amount,
      b.start_date,
      b.end_date,
      b.is_archived,
      b.created_at
    FROM budgets b
    LEFT JOIN categories c ON b.category_id = c.id
  ''';

  /// Ambil semua budget aktif (belum archived).
  Future<List<BudgetModel>> getActiveAll() async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      '$_baseQuery WHERE b.is_archived = 0 '
      'ORDER BY b.end_date ASC',
    );
    return result.map((map) => BudgetModel.fromMap(map)).toList();
  }

  /// Ambil budget yang overlap dengan periode tertentu.
  Future<List<BudgetModel>> getByDateRange({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      '''
      $_baseQuery
      WHERE b.is_archived = 0
        AND b.start_date <= ?
        AND b.end_date >= ?
      ORDER BY b.end_date ASC
      ''',
      [endDate.toIso8601String(), startDate.toIso8601String()],
    );
    return result.map((map) => BudgetModel.fromMap(map)).toList();
  }

  /// Ambil budget yang sudah expired.
  Future<List<BudgetModel>> getExpiredBudgets() async {
    final db = await _appDatabase.database;
    final now = DateTime.now().toIso8601String();
    final result = await db.rawQuery(
      '$_baseQuery WHERE b.end_date < ? AND b.is_archived = 0',
      [now],
    );
    return result.map((map) => BudgetModel.fromMap(map)).toList();
  }

  /// Ambil budget by ID.
  Future<BudgetModel?> getById(String id) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      '$_baseQuery WHERE b.id = ? LIMIT 1',
      [id],
    );
    if (result.isEmpty) return null;
    return BudgetModel.fromMap(result.first);
  }

  Future<void> insert(BudgetModel budget) async {
    final db = await _appDatabase.database;
    await db.insert('budgets', budget.toMap());
  }

  Future<void> update(BudgetModel budget) async {
    final db = await _appDatabase.database;
    await db.update(
      'budgets',
      budget.toMap(),
      where: 'id = ?',
      whereArgs: [budget.id],
    );
  }

  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  /// Soft delete (archive).
  Future<void> archive(String id) async {
    final db = await _appDatabase.database;
    await db.update(
      'budgets',
      {'is_archived': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
