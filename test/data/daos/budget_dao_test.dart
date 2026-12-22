import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/database/daos/budget_dao.dart';
import 'package:fintrack/data/database/daos/category_dao.dart';
import 'package:fintrack/data/models/budget_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'dao_test_helper.dart';

BudgetModel sampleBudget({
  String id = 'b1',
  String categoryId = 'cat-food',
  int limitAmount = 500000,
  String startDate = '2024-05-01T00:00:00.000',
  String endDate = '2024-05-31T23:59:59.000',
  int isArchived = 0,
}) {
  return BudgetModel(
    id: id,
    categoryId: categoryId,
    limitAmount: limitAmount,
    startDate: startDate,
    endDate: endDate,
    isArchived: isArchived,
    createdAt: '2024-05-01T00:00:00.000',
  );
}

void main() {
  late BudgetDao dao;

  setUpAll(initDaoTestDatabase);

  setUp(() async {
    await resetDaoTestDatabase();
    await CategoryDao(AppDatabase()).insert(sampleCategory());
    dao = BudgetDao(AppDatabase());
  });

  tearDown(() async {
    await AppDatabase().close();
  });

  test('insert lalu getActiveAll menyertakan nama kategori', () async {
    await dao.insert(sampleBudget());

    final result = await dao.getActiveAll();

    expect(result, hasLength(1));
    expect(result.first.id, 'b1');
    expect(result.first.categoryName, 'Makanan');
    expect(result.first.limitAmount, 500000);
  });

  test('getActiveAll mengurutkan dari end_date terdekat', () async {
    await dao.insert(
      sampleBudget(id: 'jauh', endDate: '2024-12-31T23:59:59.000'),
    );
    await dao.insert(
      sampleBudget(id: 'dekat', endDate: '2024-05-15T23:59:59.000'),
    );

    final result = await dao.getActiveAll();

    expect(result.map((e) => e.id), ['dekat', 'jauh']);
  });

  test('getActiveAll tidak mengambil budget yang diarsipkan', () async {
    await dao.insert(sampleBudget(id: 'aktif'));
    await dao.insert(sampleBudget(id: 'arsip', isArchived: 1));

    final result = await dao.getActiveAll();

    expect(result.map((e) => e.id), ['aktif']);
  });

  test('getById mengembalikan null bila tidak ada', () async {
    expect(await dao.getById('tidak-ada'), isNull);
  });

  test('update mengubah limit anggaran', () async {
    await dao.insert(sampleBudget());

    await dao.update(sampleBudget(limitAmount: 750000));

    final result = await dao.getById('b1');
    expect(result!.limitAmount, 750000);
  });

  test('archive melakukan soft delete', () async {
    await dao.insert(sampleBudget());

    await dao.archive('b1');

    expect(await dao.getActiveAll(), isEmpty);
    final archived = await dao.getById('b1');
    expect(archived!.isArchived, 1);
  });

  test('delete menghapus anggaran', () async {
    await dao.insert(sampleBudget());

    await dao.delete('b1');

    expect(await dao.getById('b1'), isNull);
  });

  test('getExpiredBudgets hanya yang sudah lewat dan belum diarsipkan',
      () async {
    await dao.insert(
      sampleBudget(
        id: 'lalu',
        startDate: '2020-01-01T00:00:00.000',
        endDate: '2020-01-31T23:59:59.000',
      ),
    );
    await dao.insert(
      sampleBudget(
        id: 'depan',
        startDate: '2099-01-01T00:00:00.000',
        endDate: '2099-12-31T23:59:59.000',
      ),
    );
    await dao.insert(
      sampleBudget(
        id: 'lalu-arsip',
        startDate: '2020-01-01T00:00:00.000',
        endDate: '2020-01-31T23:59:59.000',
        isArchived: 1,
      ),
    );

    final result = await dao.getExpiredBudgets();

    expect(result.map((e) => e.id), ['lalu']);
  });

  test('getExpiredBudgets diurutkan dari yang paling lama berakhir', () async {
    await dao.insert(
      sampleBudget(
        id: 'lama',
        startDate: '2020-01-01T00:00:00.000',
        endDate: '2020-01-31T23:59:59.999',
      ),
    );
    await dao.insert(
      sampleBudget(
        id: 'baru',
        startDate: '2021-01-01T00:00:00.000',
        endDate: '2021-01-31T23:59:59.999',
      ),
    );

    final result = await dao.getExpiredBudgets();

    expect(result.map((e) => e.id), ['lama', 'baru']);
  });

  test(
      'getExpiredBudgets tidak menganggap periode berakhir hari ini '
      'sebagai kedaluwarsa', () async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    // Bentuk data lama: akhir periode di 00:00 hari terakhir.
    await dao.insert(
      sampleBudget(
        id: 'hari-ini',
        startDate: '2020-01-01T00:00:00.000',
        endDate:
            DateTime(today.year, today.month, today.day - 1).toIso8601String(),
      ),
    );
    await dao.insert(
      sampleBudget(
        id: 'masih-jalan',
        startDate: '2020-01-01T00:00:00.000',
        endDate: DateTime(
          today.year,
          today.month,
          today.day,
          23,
          59,
          59,
          999,
        ).toIso8601String(),
      ),
    );

    final result = await dao.getExpiredBudgets();

    // Hanya periode yang benar-benar sudah lewat (kemarin) yang terambil.
    expect(result.map((e) => e.id), ['hari-ini']);
  });

  test('CHECK menolak limit 0', () async {
    expect(
      () => dao.insert(sampleBudget(limitAmount: 0)),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('foreign key menolak kategori yang tidak ada', () async {
    expect(
      () => dao.insert(sampleBudget(categoryId: 'cat-hantu')),
      throwsA(isA<DatabaseException>()),
    );
  });
}
