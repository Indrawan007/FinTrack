import 'package:fintrack/core/constants/app_enums.dart';

import '../entities/category_entity.dart';

/// Kontrak repository untuk operasi kategori.
abstract class CategoryRepository {
  /// Mengambil semua kategori, dengan filter opsional berdasarkan [type].
  Future<List<CategoryEntity>> getCategories({TransactionType? type});

  /// Mengambil kategori berdasarkan [id].
  Future<CategoryEntity?> getCategoryById(String id);

  /// Menambahkan kategori baru.
  Future<void> addCategory(CategoryEntity category);

  /// Memperbarui kategori yang sudah ada.
  Future<void> updateCategory(CategoryEntity category);

  /// Menghapus kategori berdasarkan [id].
  Future<void> deleteCategory(String id);

  /// Memasukkan kategori default (dipanggil saat pertama kali install).
  Future<void> insertDefaultCategories();
}
