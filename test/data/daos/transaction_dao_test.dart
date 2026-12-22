import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/database/daos/category_dao.dart';
import 'package:fintrack/data/database/daos/transaction_dao.dart';
import 'package:fintrack/data/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'dao_test_helper.dart';

TransactionModel sampleTransaction({
  required String id,
  required int amount,
  String type = 'expense',
  String categoryId = 'cat-food',
  String note = '',
  required String date,
}) {
  return TransactionModel(
    id: id,
    amount: amount,
    type: type,
    categoryId: categoryId,
    note: note,
    date: date,
    createdAt: '${date.substring(0, 10)}T00:00:00.000',
  );
}

void main() {
  late TransactionDao dao;

  setUpAll(initDaoTestDatabase);

  setUp(() async {
    await resetDaoTestDatabase();
    await CategoryDao(AppDatabase()).insert(sampleCategory());
    dao = TransactionDao(AppDatabase());
  });

  tearDown(() async {
    await AppDatabase().close();
  });

  test('insert lalu getAll menyertakan nama & ikon kategori', () async {
    await dao.insert(
      sampleTransaction(id: 't1', amount: 25000, date: '2024-05-01T10:00:00'),
    );

    final result = await dao.getAll();

    expect(result, hasLength(1));
    expect(result.first.amount, 25000);
    expect(result.first.categoryName, 'Makanan');
    expect(result.first.categoryIcon, 'restaurant');
  });

  test('getAll mengurutkan dari tanggal terbaru', () async {
    await dao.insert(
      sampleTransaction(id: 'lama', amount: 1000, date: '2024-05-01T08:00:00'),
    );
    await dao.insert(
      sampleTransaction(id: 'baru', amount: 2000, date: '2024-05-03T08:00:00'),
    );

    final result = await dao.getAll();

    expect(result.map((e) => e.id), ['baru', 'lama']);
  });

  test('getAll memfilter tipe dan rentang tanggal', () async {
    await dao.insert(
      sampleTransaction(id: 'a', amount: 1000, date: '2024-05-01T08:00:00'),
    );
    await dao.insert(
      sampleTransaction(
        id: 'b',
        amount: 5000000,
        type: 'income',
        date: '2024-05-02T08:00:00',
      ),
    );
    await dao.insert(
      sampleTransaction(id: 'c', amount: 3000, date: '2024-06-01T08:00:00'),
    );

    final expense = await dao.getAll(type: 'expense');
    final mei = await dao.getAll(
      startDate: '2024-05-01T00:00:00',
      endDate: '2024-05-31T23:59:59',
    );

    expect(expense.map((e) => e.id), ['c', 'a']);
    expect(mei.map((e) => e.id), ['b', 'a']);
  });

  test('getAll mendukung limit dan offset', () async {
    for (var i = 1; i <= 5; i++) {
      await dao.insert(
        sampleTransaction(
          id: 't$i',
          amount: i * 1000,
          date: '2024-05-0${i}T08:00:00',
        ),
      );
    }

    final firstPage = await dao.getAll(limit: 2);
    final secondPage = await dao.getAll(limit: 2, offset: 2);

    expect(firstPage.map((e) => e.id), ['t5', 't4']);
    expect(secondPage.map((e) => e.id), ['t3', 't2']);
  });

  test('update mengubah nominal transaksi', () async {
    await dao.insert(
      sampleTransaction(id: 't1', amount: 25000, date: '2024-05-01T10:00:00'),
    );

    await dao.update(
      sampleTransaction(id: 't1', amount: 40000, date: '2024-05-01T10:00:00'),
    );

    final result = await dao.getAll();
    expect(result.single.amount, 40000);
  });

  test('delete menghapus transaksi', () async {
    await dao.insert(
      sampleTransaction(id: 't1', amount: 25000, date: '2024-05-01T10:00:00'),
    );

    await dao.delete('t1');

    expect(await dao.getAll(), isEmpty);
  });

  test('getTotal menjumlahkan sesuai tipe dan rentang', () async {
    await dao.insert(
      sampleTransaction(id: 'a', amount: 10000, date: '2024-05-01T08:00:00'),
    );
    await dao.insert(
      sampleTransaction(id: 'b', amount: 15000, date: '2024-05-20T08:00:00'),
    );
    await dao.insert(
      sampleTransaction(id: 'c', amount: 99000, date: '2024-06-01T08:00:00'),
    );

    final total = await dao.getTotal(
      type: 'expense',
      startDate: '2024-05-01T00:00:00',
      endDate: '2024-05-31T23:59:59',
    );

    expect(total, 25000);
  });

  test('getTotal mengembalikan 0 saat tidak ada data', () async {
    final total = await dao.getTotal(
      type: 'income',
      startDate: '2024-01-01T00:00:00',
      endDate: '2024-12-31T23:59:59',
    );

    expect(total, 0);
  });

  test('getTotals menjumlah income & expense dalam satu panggilan', () async {
    await CategoryDao(AppDatabase()).insert(
      sampleCategory(id: 'cat-salary', name: 'Gaji', type: 'income'),
    );
    await dao.insert(
      sampleTransaction(id: 'a', amount: 15000, date: '2024-05-02T08:00:00'),
    );
    await dao.insert(
      sampleTransaction(
        id: 'b',
        amount: 900000,
        type: 'income',
        categoryId: 'cat-salary',
        date: '2024-05-03T08:00:00',
      ),
    );
    // Di luar rentang: tidak boleh ikut terhitung.
    await dao.insert(
      sampleTransaction(id: 'c', amount: 7000, date: '2024-06-01T08:00:00'),
    );

    final totals = await dao.getTotals(
      startDate: '2024-05-01T00:00:00',
      endDate: '2024-05-31T23:59:59',
    );

    expect(totals.expense, 15000);
    expect(totals.income, 900000);
    expect(totals.balance, 885000);
  });

  test('getTotals mengembalikan nol saat rentang kosong', () async {
    final totals = await dao.getTotals(
      startDate: '2024-01-01T00:00:00',
      endDate: '2024-01-31T23:59:59',
    );

    expect(totals.income, 0);
    expect(totals.expense, 0);
  });

  test('getTotalsByCategory mengelompokkan income & expense', () async {
    await CategoryDao(AppDatabase()).insert(
      sampleCategory(id: 'cat-salary', name: 'Gaji', type: 'income'),
    );
    await dao.insert(
      sampleTransaction(id: 'a', amount: 20000, date: '2024-05-01T08:00:00'),
    );
    await dao.insert(
      sampleTransaction(
        id: 'b',
        amount: 5000000,
        type: 'income',
        categoryId: 'cat-salary',
        date: '2024-05-02T08:00:00',
      ),
    );

    final totals = await dao.getTotalsByCategory(
      startDate: '2024-05-01T00:00:00',
      endDate: '2024-05-31T23:59:59',
    );

    expect(totals['Makanan']!.expense, 20000);
    expect(totals['Makanan']!.income, 0);
    expect(totals['Gaji']!.income, 5000000);
  });

  test('getTotalsByDay memakai key YYYY-MM-DD', () async {
    await dao.insert(
      sampleTransaction(id: 'a', amount: 10000, date: '2024-05-01T08:00:00'),
    );
    await dao.insert(
      sampleTransaction(id: 'b', amount: 5000, date: '2024-05-01T19:00:00'),
    );

    final totals = await dao.getTotalsByDay(
      startDate: '2024-05-01T00:00:00',
      endDate: '2024-05-31T23:59:59',
    );

    expect(totals.keys, ['2024-05-01']);
    expect(totals['2024-05-01']!.expense, 15000);
  });

  test('getTotalsByMonth memakai key YYYY-MM', () async {
    await dao.insert(
      sampleTransaction(id: 'a', amount: 10000, date: '2024-05-01T08:00:00'),
    );
    await dao.insert(
      sampleTransaction(id: 'b', amount: 5000, date: '2024-06-01T08:00:00'),
    );

    final totals = await dao.getTotalsByMonth(
      startDate: '2024-01-01T00:00:00',
      endDate: '2024-12-31T23:59:59',
    );

    expect(totals.keys.toList()..sort(), ['2024-05', '2024-06']);
    expect(totals['2024-05']!.expense, 10000);
  });

  test('getExpenseByCategoryPerDay hanya mengambil pengeluaran', () async {
    await dao.insert(
      sampleTransaction(id: 'a', amount: 20000, date: '2024-05-01T08:00:00'),
    );
    await dao.insert(
      sampleTransaction(
        id: 'b',
        amount: 30000,
        date: '2024-05-01T20:00:00',
      ),
    );
    await dao.insert(
      sampleTransaction(
        id: 'c',
        amount: 1000000,
        type: 'income',
        date: '2024-05-01T21:00:00',
      ),
    );

    final expenses = await dao.getExpenseByCategoryPerDay(
      startDate: '2024-05-01T00:00:00',
      endDate: '2024-05-31T23:59:59',
    );

    expect(expenses, hasLength(1));
    expect(expenses.single.categoryName, 'Makanan');
    expect(expenses.single.amount, 50000);
    expect(expenses.single.day, DateTime(2024, 5, 1));
  });

  test('CHECK menolak nominal 0 atau negatif', () async {
    expect(
      () => dao.insert(
        sampleTransaction(id: 'x', amount: 0, date: '2024-05-01T08:00:00'),
      ),
      throwsA(isA<DatabaseException>()),
    );
    expect(
      () => dao.insert(
        sampleTransaction(id: 'y', amount: -500, date: '2024-05-01T08:00:00'),
      ),
      throwsA(isA<DatabaseException>()),
    );
  });

  test('foreign key menolak kategori yang tidak ada', () async {
    expect(
      () => dao.insert(
        sampleTransaction(
          id: 'z',
          amount: 1000,
          categoryId: 'cat-hantu',
          date: '2024-05-01T08:00:00',
        ),
      ),
      throwsA(isA<DatabaseException>()),
    );
  });
}
