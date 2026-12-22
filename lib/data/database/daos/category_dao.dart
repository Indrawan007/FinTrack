import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/models/category_model.dart';
import 'package:sqflite/sqflite.dart';

/// Data Access Object untuk operasi CRUD tabel `categories`.
///
/// DAO memisahkan logika query SQL dari repository,
/// membuat kode lebih terorganisir dan mudah ditest.
class CategoryDao {
  final AppDatabase _appDatabase;

  CategoryDao(this._appDatabase);

  /// Mengambil semua kategori, dengan filter opsional [type].
  Future<List<CategoryModel>> getAll({String? type}) async {
    final db = await _appDatabase.database;

    List<Map<String, dynamic>> result;
    if (type != null) {
      result = await db.query(
        'categories',
        where: 'type = ?',
        whereArgs: [type],
        orderBy: 'name ASC',
      );
    } else {
      result = await db.query('categories', orderBy: 'name ASC');
    }

    return result.map((map) => CategoryModel.fromMap(map)).toList();
  }

  /// Mengambil kategori berdasarkan [id].
  Future<CategoryModel?> getById(String id) async {
    final db = await _appDatabase.database;
    final result = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (result.isEmpty) return null;
    return CategoryModel.fromMap(result.first);
  }

  /// Menyimpan kategori baru.
  Future<void> insert(CategoryModel category) async {
    final db = await _appDatabase.database;
    await db.insert('categories', category.toMap());
  }

  /// Memperbarui kategori yang sudah ada.
  Future<void> update(CategoryModel category) async {
    final db = await _appDatabase.database;
    await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  /// Menghapus kategori berdasarkan [id].
  Future<void> delete(String id) async {
    final db = await _appDatabase.database;
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  /// Memasukkan batch kategori (untuk default data).
  Future<void> insertBatch(List<CategoryModel> categories) async {
    final db = await _appDatabase.database;
    final batch = db.batch();

    for (final category in categories) {
      batch.insert(
        'categories',
        category.toMap(),
        // Idempoten: baris dengan id yang sama diabaikan, bukan melempar
        // (`null` = ABORT bawaan SQLite, bukan "ignore" seperti dugaan
        // komentar sebelumnya).
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    await batch.commit(noResult: true);
  }

  /// Mengecek apakah tabel kategori kosong.
  Future<bool> isEmpty() async {
    final db = await _appDatabase.database;
    final result =
        await db.rawQuery('SELECT COUNT(*) as count FROM categories');
    final count = result.first['count'] as int;
    return count == 0;
  }
}
