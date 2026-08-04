import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/models/budget_model.dart';

/// DAO untuk operasi CRUD tabel `budgets`.
class BudgetDao {
  final AppDatabase _appDatabase;

  BudgetDao(this._appDatabase);

  /// Query dengan JOIN ke tabel categories.
  static const String _baseQuery = '''
    SELECT
      b.id,
      b.category_id,
      c.name as category_name,
      b.limit_amount,
      b.month,
      b.year,
      b.created_at
    FROM budgets b
    LEFT JOIN categories c ON b.category_id = c.id
  ''';

  /// Mengambil budget berdasarkan bulan dan tahun.
  Future<List<BudgetModel>> getByPeriod({
    required int month,
    required int year,
  }) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      '$_baseQuery WHERE b.month = ? AND b.year = ? ORDER BY c.name ASC',
      [month, year],
    );

    return result.map((map) => BudgetModel.fromMap(map)).toList();
  }

  /// Mengambil budget berdasarkan [id].
  Future<BudgetModel?> getById(String id) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      '$_baseQuery WHERE b.id = ? LIMIT 1',
      [id],
    );

    if (result.isEmpty) return null;
    return BudgetModel.fromMap(result.first);
  }

  /// Mengambil budget berdasarkan kategori dan periode.
  Future<BudgetModel?> getByCategory({
    required String categoryId,
    required int month,
    required int year,
  }) async {
    final db = await _appDatabase.database;
    final result = await db.rawQuery(
      '$_baseQuery WHERE b.category_id = ? AND b.month = ? AND b.year = ? LIMIT 1',
      [categoryId, month, year],
    );

    if (result.isEmpty) return null;
    return BudgetModel.fromMap(result.first);
  }

  /// Menyimpan budget baru.
  Future<void> insert(BudgetModel budget) async {
    final db = await _appDatabase.database;
    await db.insert('budgets', budget.toMap());
  }

  /// Memperbarui budget.
  Future<void> update(BudgetModel budget) async {
    final db = await _appDatabase.database;
    await db.update(
      'budgets',
      budget.toMap(),
      where: 'id = ?',
      whereArgs: [budget.id],
    );
  }

  /// Menghapus budget berdasarkan [id].
  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    await db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }
}
