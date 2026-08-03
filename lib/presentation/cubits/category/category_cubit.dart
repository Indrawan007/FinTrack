import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/usecases/manage_category.dart';
import 'package:fintrack/presentation/cubits/category/category_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entites/category_entity.dart';

/// Cubit untuk mengelola state kategori.
class CategoryCubit extends Cubit<CategoryState> {
  final ManageCategory _manageCategory;

  CategoryCubit({required ManageCategory manageCategory})
      : _manageCategory = manageCategory,
        super(const CategoryInitial());

  /// Memuat semua kategori, dengan filter opsional.
  Future<void> loadCategories({TransactionType? type}) async {
    emit(const CategoryLoading());

    try {
      final categories = await _manageCategory.getAll(type: type);
      emit(CategoryLoaded(categories));
    } catch (e) {
      emit(CategoryError('Gagal memuat kategori: ${e.toString()}'));
    }
  }

  /// Menambahkan kategori baru dan me-refresh daftar.
  Future<void> addCategory(CategoryEntity category) async {
    try {
      await _manageCategory.add(category);
      await loadCategories();
    } catch (e) {
      emit(CategoryError('Gagal menambahkan kategori: ${e.toString()}'));
    }
  }

  /// Menghapus kategori dan me-refresh daftar.
  Future<void> deleteCategory(String id) async {
    try {
      await _manageCategory.delete(id);
      await loadCategories();
    } catch (e) {
      emit(CategoryError('Gagal menghapus kategori: ${e.toString()}'));
    }
  }
}
