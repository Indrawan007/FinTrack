import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/domain/repositories/category_repository.dart';

import '../entities/category_entity.dart';

/// Use case untuk mengelola kategori (CRUD).
///
/// Digabung dalam satu class karena operasinya sederhana
/// dan saling terkait erat.
class ManageCategory {
  final CategoryRepository _repository;

  ManageCategory(this._repository);

  /// Mengambil semua kategori, filter opsional berdasarkan [type].
  Future<List<CategoryEntity>> getAll({TransactionType? type}) {
    return _repository.getCategories(type: type);
  }

  /// Menambahkan kategori baru.
  ///
  /// Nama wajib unik (tanpa peduli huruf besar/kecil), karena ringkasan per
  /// kategori dikunci dengan nama: dua kategori bernama sama membuat
  /// pengeluarannya tergabung dalam satu potongan grafik (audit E10).
  Future<void> add(CategoryEntity category) async {
    final name = _validatedName(category);
    await _ensureNameAvailable(name);
    return _repository.addCategory(category);
  }

  /// Memperbarui kategori.
  Future<void> update(CategoryEntity category) async {
    final name = _validatedName(category);
    await _ensureNameAvailable(name, exceptId: category.id);
    return _repository.updateCategory(category);
  }

  /// Nama yang sudah di-trim, atau [ArgumentError] bila kosong.
  String _validatedName(CategoryEntity category) {
    final name = category.name.trim();
    if (name.isEmpty) {
      throw ArgumentError(ErrorStrings.categoryNameRequired);
    }
    return name;
  }

  /// Pastikan [name] belum dipakai kategori lain (selain [exceptId]).
  Future<void> _ensureNameAvailable(String name, {String? exceptId}) async {
    final existing = await _repository.getCategories();
    final normalized = name.toLowerCase();

    final isDuplicate = existing.any(
      (category) =>
          category.id != exceptId &&
          category.name.trim().toLowerCase() == normalized,
    );
    if (isDuplicate) {
      throw ArgumentError(ErrorStrings.categoryNameDuplicate);
    }
  }

  /// Menghapus kategori berdasarkan [id].
  Future<void> delete(String id) {
    return _repository.deleteCategory(id);
  }

  /// Memasukkan kategori default.
  Future<void> insertDefaults() {
    return _repository.insertDefaultCategories();
  }
}
