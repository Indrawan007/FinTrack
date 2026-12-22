import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/data/database/app_database.dart';
import 'package:fintrack/data/database/daos/category_dao.dart';
import 'package:fintrack/data/database/daos/transaction_dao.dart';
import 'package:fintrack/data/repositories/transaction_repository_impl.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';

import '../daos/dao_test_helper.dart';

TransactionEntity transaction({
  required String id,
  int amount = 25000,
  TransactionType type = TransactionType.expense,
  String categoryId = 'cat-food',
  String note = '',
  required DateTime date,
}) {
  return TransactionEntity(
    id: id,
    amount: amount,
    type: type,
    categoryId: categoryId,
    note: note,
    date: date,
    createdAt: DateTime(2024, 1, 1),
  );
}

void main() {
  late TransactionRepositoryImpl repository;

  setUpAll(initDaoTestDatabase);

  setUp(() async {
    await resetDaoTestDatabase();
    final categoryDao = CategoryDao(AppDatabase());
    await categoryDao.insert(sampleCategory());
    await categoryDao.insert(
      sampleCategory(id: 'cat-salary', name: 'Gaji', type: 'income'),
    );
    repository = TransactionRepositoryImpl(TransactionDao(AppDatabase()));
  });

  tearDown(() async {
    await AppDatabase().close();
  });

  test('addTransaction lalu getTransactions mengembalikan entity lengkap',
      () async {
    await repository.addTransaction(
      transaction(
        id: 't1',
        amount: 40000,
        date: DateTime(2024, 5, 1, 9),
        note: 'sarapan',
      ),
    );
    await repository.addTransaction(
      transaction(
        id: 't2',
        amount: 5000000,
        type: TransactionType.income,
        categoryId: 'cat-salary',
        date: DateTime(2024, 5, 2, 9),
      ),
    );

    final result = await repository.getTransactions();

    expect(result, hasLength(2));
    // Urut tanggal terbaru lebih dulu.
    expect(result.first.id, 't2');
    expect(result.first.type, TransactionType.income);
    expect(result.first.amount, 5000000);
    expect(result.first.categoryName, 'Gaji');
    expect(result.last.note, 'sarapan');
    expect(result.last.type, TransactionType.expense);
    expect(result.last.categoryName, 'Makanan');
  });

  test('getTransactions memfilter tipe dan rentang tanggal', () async {
    await repository.addTransaction(
      transaction(id: 't1', date: DateTime(2024, 5, 1, 8)),
    );
    await repository.addTransaction(
      transaction(id: 't2', date: DateTime(2024, 5, 10, 8)),
    );
    await repository.addTransaction(
      transaction(
        id: 't3',
        type: TransactionType.income,
        categoryId: 'cat-salary',
        date: DateTime(2024, 5, 20, 8),
      ),
    );

    final expenses = await repository.getTransactions(
      type: TransactionType.expense,
    );
    expect(expenses.map((item) => item.id), ['t2', 't1']);

    final inRange = await repository.getTransactions(
      startDate: DateTime(2024, 5, 5),
      endDate: DateTime(2024, 5, 15),
    );
    expect(inRange.map((item) => item.id), ['t2']);
  });

  test('getTransactions mendukung paginasi limit/offset', () async {
    for (var i = 1; i <= 5; i++) {
      await repository.addTransaction(
        transaction(id: 't$i', date: DateTime(2024, 5, i, 8)),
      );
    }

    final firstPage = await repository.getTransactions(limit: 2);
    expect(firstPage.map((item) => item.id), ['t5', 't4']);

    final secondPage = await repository.getTransactions(limit: 2, offset: 2);
    expect(secondPage.map((item) => item.id), ['t3', 't2']);
  });

  test('updateTransaction mengubah nominal dan catatan', () async {
    await repository.addTransaction(
      transaction(id: 't1', amount: 10000, date: DateTime(2024, 5, 1, 8)),
    );

    await repository.updateTransaction(
      transaction(
        id: 't1',
        amount: 17500,
        note: 'diperbarui',
        date: DateTime(2024, 5, 1, 8),
      ),
    );

    final result = await repository.getTransactions();
    expect(result.single.amount, 17500);
    expect(result.single.note, 'diperbarui');
  });

  test('deleteTransaction menghapus baris', () async {
    await repository.addTransaction(
      transaction(id: 't1', date: DateTime(2024, 5, 1, 8)),
    );
    await repository.addTransaction(
      transaction(id: 't2', date: DateTime(2024, 5, 2, 8)),
    );

    await repository.deleteTransaction('t1');

    final result = await repository.getTransactions();
    expect(result.map((item) => item.id), ['t2']);
  });

  test('getTotalIncome dan getTotalExpense menjumlah sesuai tipe', () async {
    await repository.addTransaction(
      transaction(id: 't1', amount: 30000, date: DateTime(2024, 5, 1, 8)),
    );
    await repository.addTransaction(
      transaction(id: 't2', amount: 20000, date: DateTime(2024, 5, 3, 8)),
    );
    await repository.addTransaction(
      transaction(
        id: 't3',
        amount: 900000,
        type: TransactionType.income,
        categoryId: 'cat-salary',
        date: DateTime(2024, 5, 4, 8),
      ),
    );

    expect(
      await repository.getTotalExpense(
        startDate: DateTime(2024, 5, 1),
        endDate: DateTime(2024, 5, 31, 23, 59),
      ),
      50000,
    );
    expect(
      await repository.getTotalIncome(
        startDate: DateTime(2024, 5, 1),
        endDate: DateTime(2024, 5, 31, 23, 59),
      ),
      900000,
    );
  });

  test('getTotals menjumlah income & expense sekaligus', () async {
    await repository.addTransaction(
      transaction(id: 't1', amount: 30000, date: DateTime(2024, 5, 1, 8)),
    );
    await repository.addTransaction(
      transaction(
        id: 't2',
        amount: 500000,
        type: TransactionType.income,
        categoryId: 'cat-salary',
        date: DateTime(2024, 5, 2, 8),
      ),
    );

    final totals = await repository.getTotals(
      startDate: DateTime(2024, 5, 1),
      endDate: DateTime(2024, 5, 31, 23, 59),
    );

    expect(totals.expense, 30000);
    expect(totals.income, 500000);
  });

  test('getTotalsByCategory mengelompokkan per kategori', () async {
    await repository.addTransaction(
      transaction(id: 't1', amount: 30000, date: DateTime(2024, 5, 1, 8)),
    );
    await repository.addTransaction(
      transaction(id: 't2', amount: 20000, date: DateTime(2024, 5, 2, 8)),
    );
    await repository.addTransaction(
      transaction(
        id: 't3',
        amount: 500000,
        type: TransactionType.income,
        categoryId: 'cat-salary',
        date: DateTime(2024, 5, 3, 8),
      ),
    );

    final totals = await repository.getTotalsByCategory(
      startDate: DateTime(2024, 5, 1),
      endDate: DateTime(2024, 5, 31, 23, 59),
    );

    // Kunci map adalah nama kategori (join), bukan id.
    expect(totals['Makanan']?.expense, 50000);
    expect(totals['Makanan']?.income, 0);
    expect(totals['Gaji']?.income, 500000);
  });

  test('getTotalsByDay memakai kunci tanggal tanpa jam', () async {
    await repository.addTransaction(
      transaction(id: 't1', amount: 30000, date: DateTime(2024, 5, 1, 8)),
    );
    await repository.addTransaction(
      transaction(id: 't2', amount: 20000, date: DateTime(2024, 5, 1, 20)),
    );

    final totals = await repository.getTotalsByDay(
      startDate: DateTime(2024, 5, 1),
      endDate: DateTime(2024, 5, 31, 23, 59),
    );

    expect(totals.keys.single, DateTime(2024, 5, 1));
    expect(totals[DateTime(2024, 5, 1)]?.expense, 50000);
  });

  test('getTotalsByMonth memakai kunci tanggal 1 tiap bulan', () async {
    await repository.addTransaction(
      transaction(id: 't1', amount: 30000, date: DateTime(2024, 5, 10, 8)),
    );
    await repository.addTransaction(
      transaction(id: 't2', amount: 15000, date: DateTime(2024, 6, 2, 8)),
    );

    final totals = await repository.getTotalsByMonth(
      startDate: DateTime(2024, 1, 1),
      endDate: DateTime(2024, 12, 31, 23, 59),
    );

    expect(totals.keys, containsAll([DateTime(2024, 5), DateTime(2024, 6)]));
    expect(totals[DateTime(2024, 5)]?.expense, 30000);
    expect(totals[DateTime(2024, 6)]?.expense, 15000);
  });

  test('getExpenseByCategoryPerDay mengembalikan pengeluaran per hari',
      () async {
    await repository.addTransaction(
      transaction(id: 't1', amount: 30000, date: DateTime(2024, 5, 1, 8)),
    );
    await repository.addTransaction(
      transaction(id: 't2', amount: 12000, date: DateTime(2024, 5, 2, 8)),
    );
    // Pemasukan tidak boleh ikut terhitung.
    await repository.addTransaction(
      transaction(
        id: 't3',
        amount: 500000,
        type: TransactionType.income,
        categoryId: 'cat-salary',
        date: DateTime(2024, 5, 2, 8),
      ),
    );

    final expenses = await repository.getExpenseByCategoryPerDay(
      startDate: DateTime(2024, 5, 1),
      endDate: DateTime(2024, 5, 31, 23, 59),
    );

    expect(expenses, hasLength(2));
    expect(expenses.every((item) => item.categoryName == 'Makanan'), isTrue);
    expect(
      expenses.map((item) => item.amount).reduce((a, b) => a + b),
      42000,
    );
  });
}
