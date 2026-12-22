import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/database/daos/category_dao.dart';
import 'package:fintrack/data/models/category_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'dao_test_helper.dart';

void main() {
  late CategoryDao dao;

  setUpAll(initDaoTestDatabase);

  setUp(() async {
    await resetDaoTestDatabase();
    dao = CategoryDao(AppDatabase());
  });

  tearDown(() async {
    await AppDatabase().close();
  });

  test('tabel kategori kosong pada database baru', () async {
    expect(await dao.isEmpty(), isTrue);
  });

  test('insert lalu getAll,urut nama', () async {
    await dao.insert(sampleCategory(id: 'c2', name: 'Transportasi'));
    await dao.insert(sampleCategory(id: 'c1', name: 'Belanja'));

    final result = await dao.getAll();

    expect(result.map((e) => e.name), ['Belanja', 'Transportasi']);
  });

  test('getAll dengan filter type', () async {
    await dao.insert(sampleCategory(id: 'e1', name: 'Makanan'));
    await dao.insert(
      sampleCategory(id: 'i1', name: 'Gaji', type: 'income'),
    );

    final income = await dao.getAll(type: 'income');
    final expense = await dao.getAll(type: 'expense');

    expect(income, hasLength(1));
    expect(income.first.id, 'i1');
    expect(expense, hasLength(1));
    expect(expense.first.id, 'e1');
  });

  test('getById mengembalikan null bila tidak ada', () async {
    expect(await dao.getById('tidak-ada'), isNull);
  });

  test('update mengubah nama kategori', () async {
    await dao.insert(sampleCategory());
    final existing = await dao.getById('cat-food');

    await dao.update(
      CategoryModel(
        id: existing!.id,
        name: 'Makan & Minum',
        icon: existing.icon,
        type: existing.type,
        createdAt: existing.createdAt,
      ),
    );

    final updated = await dao.getById('cat-food');
    expect(updated!.name, 'Makan & Minum');
  });

  test('delete menghapus kategori', () async {
    await dao.insert(sampleCategory());

    await dao.delete('cat-food');

    expect(await dao.getById('cat-food'), isNull);
    expect(await dao.isEmpty(), isTrue);
  });

  test('insertBatch menyimpan beberapa kategori sekaligus', () async {
    await dao.insertBatch([
      sampleCategory(id: 'c1', name: 'Makanan'),
      sampleCategory(id: 'c2', name: 'Transportasi'),
      sampleCategory(id: 'c3', name: 'Gaji', type: 'income'),
    ]);

    expect(await dao.getAll(), hasLength(3));
  });

  test('CHECK menolak tipe kategori di luar income/expense', () async {
    expect(
      () => dao.insert(sampleCategory(type: 'transfer')),
      throwsA(isA<DatabaseException>()),
    );
  });
}
