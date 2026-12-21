import 'dart:async';

import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:fintrack/domain/usecases/manage_category.dart';
import 'package:fintrack/presentation/cubits/category/category_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/category_entity.dart';

/// Cubit untuk mengelola state kategori.
///
/// Di-register sebagai factory: setiap halaman memakai instance sendiri
/// dan menutupnya di `dispose()`.
class CategoryCubit extends Cubit<CategoryState> {
  final ManageCategory _manageCategory;

  StreamSubscription<DataChangeType>? _dataChangeSubscription;

  /// Filter tipe terakhir, dipakai saat reload otomatis.
  TransactionType? _lastType;

  CategoryCubit({required ManageCategory manageCategory})
      : _manageCategory = manageCategory,
        super(const CategoryInitial()) {
    _dataChangeSubscription = DataChangeNotifier().stream.listen(_onDataChange);
  }

  void _onDataChange(DataChangeType type) {
    if (type == DataChangeType.categoryChanged && !isClosed) {
      reload();
    }
  }

  /// Memuat semua kategori, dengan filter opsional.
  Future<void> loadCategories({TransactionType? type}) async {
    if (isClosed) return;
    emit(const CategoryLoading());
    _lastType = type;

    try {
      final categories = await _manageCategory.getAll(type: type);
      if (isClosed) return;
      emit(CategoryLoaded(categories));
    } catch (e, stackTrace) {
      AppLogger.error(
        'Gagal memuat kategori',
        error: e,
        stackTrace: stackTrace,
        name: 'CategoryCubit',
      );
      if (isClosed) return;
      emit(CategoryError('Gagal memuat kategori: ${e.toString()}'));
    }
  }

  /// Reload dengan filter terakhir.
  Future<void> reload() => loadCategories(type: _lastType);

  /// Menambahkan kategori baru dan me-refresh daftar.
  Future<void> addCategory(CategoryEntity category) async {
    try {
      await _manageCategory.add(category);
      DataChangeNotifier().notify(DataChangeType.categoryChanged);
    } catch (e, stackTrace) {
      AppLogger.error(
        'Gagal menambahkan kategori',
        error: e,
        stackTrace: stackTrace,
        name: 'CategoryCubit',
      );
      if (isClosed) return;
      emit(CategoryError('Gagal menambahkan kategori: ${e.toString()}'));
    }
  }

  /// Menghapus kategori dan me-refresh daftar.
  Future<void> deleteCategory(String id) async {
    try {
      await _manageCategory.delete(id);
      DataChangeNotifier().notify(DataChangeType.categoryChanged);
    } catch (e, stackTrace) {
      AppLogger.error(
        'Gagal menghapus kategori',
        error: e,
        stackTrace: stackTrace,
        name: 'CategoryCubit',
      );
      if (isClosed) return;
      emit(CategoryError('Gagal menghapus kategori: ${e.toString()}'));
    }
  }

  @override
  Future<void> close() async {
    await _dataChangeSubscription?.cancel();
    return super.close();
  }
}
