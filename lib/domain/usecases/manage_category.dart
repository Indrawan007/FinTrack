import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/core/constants/app_enums.dart';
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
  Future<void> add(CategoryEntity category) {
    if (category.name.trim().isEmpty) {
      throw ArgumentError(ErrorStrings.categoryNameRequired);
    }
    return _repository.addCategory(category);
  }

  /// Memperbarui kategori.
  Future<void> update(CategoryEntity category) {
    if (category.name.trim().isEmpty) {
      throw ArgumentError(ErrorStrings.categoryNameRequired);
    }
    return _repository.updateCategory(category);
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
