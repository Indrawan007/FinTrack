import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/database/daos/category_dao.dart';
import 'package:fintrack/data/repositories/category_repository_impl.dart';
import 'package:fintrack/domain/entities/category_entity.dart';
import 'package:flutter_test/flutter_test.dart';

import '../daos/dao_test_helper.dart';

CategoryEntity category({
  required String id,
  required String name,
  TransactionType type = TransactionType.expense,
}) {
  return CategoryEntity(
    id: id,
    name: name,
    icon: 'restaurant',
    type: type,
    createdAt: DateTime(2024, 1, 1),
  );
}

void main() {
  late CategoryRepositoryImpl repository;

  setUpAll(initDaoTestDatabase);

  setUp(() async {
    await resetDaoTestDatabase();
    repository = CategoryRepositoryImpl(CategoryDao(AppDatabase()));
  });

  tearDown(() async {
    await AppDatabase().close();
  });

  test('addCategory lalu getCategories mengembalikan entity', () async {
    await repository.addCategory(
      category(id: 'c1', name: 'Makanan'),
    );
    await repository.addCategory(
      category(id: 'c2', name: 'Gaji', type: TransactionType.income),
    );

    final all = await repository.getCategories();
    expect(all.map((item) => item.name), containsAll(['Makanan', 'Gaji']));
    expect(all, hasLength(2));

    final food = all.firstWhere((item) => item.id == 'c1');
    expect(food.type, TransactionType.expense);
    expect(food.icon, 'restaurant');
    expect(food.createdAt, DateTime(2024, 1, 1));
  });

  test('getCategories memfilter berdasarkan tipe', () async {
    await repository.addCategory(category(id: 'c1', name: 'Makanan'));
    await repository.addCategory(
      category(id: 'c2', name: 'Gaji', type: TransactionType.income),
    );

    final expenses = await repository.getCategories(
      type: TransactionType.expense,
    );
    final incomes = await repository.getCategories(
      type: TransactionType.income,
    );

    expect(expenses.map((item) => item.id), ['c1']);
    expect(incomes.map((item) => item.id), ['c2']);
  });

  test('getCategoryById mengembalikan null untuk id tak dikenal', () async {
    await repository.addCategory(category(id: 'c1', name: 'Makanan'));

    final found = await repository.getCategoryById('c1');
    expect(found?.name, 'Makanan');

    expect(await repository.getCategoryById('tidak-ada'), isNull);
  });

  test('updateCategory mengubah nama, ikon, dan tipe', () async {
    await repository.addCategory(category(id: 'c1', name: 'Makanan'));

    await repository.updateCategory(
      CategoryEntity(
        id: 'c1',
        name: 'Kuliner',
        icon: 'fastfood',
        type: TransactionType.expense,
        createdAt: DateTime(2024, 1, 1),
      ),
    );

    final updated = await repository.getCategoryById('c1');
    expect(updated?.name, 'Kuliner');
    expect(updated?.icon, 'fastfood');
  });

  test('deleteCategory menghapus baris', () async {
    await repository.addCategory(category(id: 'c1', name: 'Makanan'));
    await repository.addCategory(category(id: 'c2', name: 'Belanja'));

    await repository.deleteCategory('c1');

    final remaining = await repository.getCategories();
    expect(remaining.map((item) => item.id), ['c2']);
  });

  test('insertDefaultCategories mengisi 13 kategori bawaan', () async {
    await repository.insertDefaultCategories();

    final all = await repository.getCategories();
    expect(all, hasLength(13));

    final incomes = await repository.getCategories(
      type: TransactionType.income,
    );
    final expenses = await repository.getCategories(
      type: TransactionType.expense,
    );
    expect(incomes, hasLength(5));
    expect(expenses, hasLength(8));
    expect(
      incomes.map((item) => item.name),
      containsAll(['Gaji', 'Freelance', 'Investasi', 'Hadiah', 'Lainnya']),
    );
    expect(
      expenses.map((item) => item.name),
      containsAll(['Makanan', 'Transportasi', 'Belanja', 'Tagihan']),
    );
    // Id dibuat unik per kategori.
    expect(all.map((item) => item.id).toSet(), hasLength(13));
  });

  test('insertDefaultCategories tidak menggandakan data', () async {
    await repository.insertDefaultCategories();
    await repository.insertDefaultCategories();

    expect(await repository.getCategories(), hasLength(13));
  });
}
