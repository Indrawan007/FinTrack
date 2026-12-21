import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/data/database/daos/category_dao.dart';
import 'package:fintrack/data/models/category_model.dart';
import 'package:fintrack/domain/repositories/category_repository.dart';
import 'package:uuid/uuid.dart';

import '../../domain/entities/category_entity.dart';

/// Implementasi konkret dari [CategoryRepository].
///
/// Menggunakan [CategoryDao] untuk operasi database
/// dan menangani konversi antara Model dan Entity.
class CategoryRepositoryImpl implements CategoryRepository {
  final CategoryDao _dao;

  CategoryRepositoryImpl(this._dao);

  @override
  Future<List<CategoryEntity>> getCategories({TransactionType? type}) async {
    final typeStr = type == TransactionType.income
        ? 'income'
        : type == TransactionType.expense
            ? 'expense'
            : null;

    final models = await _dao.getAll(type: typeStr);
    return models.map((model) => model.toEntity()).toList();
  }

  @override
  Future<CategoryEntity?> getCategoryById(String id) async {
    final model = await _dao.getById(id);
    return model?.toEntity();
  }

  @override
  Future<void> addCategory(CategoryEntity category) async {
    final model = CategoryModel.fromEntity(category);
    await _dao.insert(model);
  }

  @override
  Future<void> updateCategory(CategoryEntity category) async {
    final model = CategoryModel.fromEntity(category);
    await _dao.update(model);
  }

  @override
  Future<void> deleteCategory(String id) async {
    await _dao.delete(id);
  }

  @override
  Future<void> insertDefaultCategories() async {
    // Cek apakah sudah ada data
    final isEmpty = await _dao.isEmpty();
    if (!isEmpty) return;

    const uuid = Uuid();
    final now = DateTime.now().toIso8601String();

    final defaults = [
      // === Kategori Pemasukan ===
      CategoryModel(
        id: uuid.v4(),
        name: 'Gaji',
        icon: 'work',
        type: 'income',
        createdAt: now,
      ),
      CategoryModel(
        id: uuid.v4(),
        name: 'Freelance',
        icon: 'laptop',
        type: 'income',
        createdAt: now,
      ),
      CategoryModel(
        id: uuid.v4(),
        name: 'Investasi',
        icon: 'trending_up',
        type: 'income',
        createdAt: now,
      ),
      CategoryModel(
        id: uuid.v4(),
        name: 'Hadiah',
        icon: 'card_giftcard',
        type: 'income',
        createdAt: now,
      ),
      CategoryModel(
        id: uuid.v4(),
        name: 'Lainnya',
        icon: 'add_circle',
        type: 'income',
        createdAt: now,
      ),

      // === Kategori Pengeluaran ===
      CategoryModel(
        id: uuid.v4(),
        name: 'Makanan',
        icon: 'restaurant',
        type: 'expense',
        createdAt: now,
      ),
      CategoryModel(
        id: uuid.v4(),
        name: 'Transportasi',
        icon: 'directions_car',
        type: 'expense',
        createdAt: now,
      ),
      CategoryModel(
        id: uuid.v4(),
        name: 'Belanja',
        icon: 'shopping_bag',
        type: 'expense',
        createdAt: now,
      ),
      CategoryModel(
        id: uuid.v4(),
        name: 'Tagihan',
        icon: 'receipt_long',
        type: 'expense',
        createdAt: now,
      ),
      CategoryModel(
        id: uuid.v4(),
        name: 'Hiburan',
        icon: 'movie',
        type: 'expense',
        createdAt: now,
      ),
      CategoryModel(
        id: uuid.v4(),
        name: 'Kesehatan',
        icon: 'local_hospital',
        type: 'expense',
        createdAt: now,
      ),
      CategoryModel(
        id: uuid.v4(),
        name: 'Pendidikan',
        icon: 'school',
        type: 'expense',
        createdAt: now,
      ),
      CategoryModel(
        id: uuid.v4(),
        name: 'Lainnya',
        icon: 'more_horiz',
        type: 'expense',
        createdAt: now,
      ),
    ];

    await _dao.insertBatch(defaults);
  }
}
