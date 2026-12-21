import 'package:fintrack/domain/entities/transaction_totals.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockTransactionRepository extends Mock implements TransactionRepository {}

void main() {
  late MockTransactionRepository repository;
  late GetSummary getSummary;

  final start = DateTime(2026, 3, 1);
  final end = DateTime(2026, 3, 31, 23, 59, 59);

  setUp(() {
    repository = MockTransactionRepository();
    getSummary = GetSummary(repository);
  });

  group('GetSummary', () {
    test('hanya menjalankan satu query agregasi per kategori', () async {
      when(
        () => repository.getTotalsByCategory(startDate: start, endDate: end),
      ).thenAnswer(
        (_) async => {
          'Makanan': const TransactionTotals(expense: 300),
          'Gaji': const TransactionTotals(income: 1000),
        },
      );

      await getSummary(startDate: start, endDate: end);

      verify(
        () => repository.getTotalsByCategory(startDate: start, endDate: end),
      ).called(1);
      // Query lama tidak boleh dipanggil lagi; tidak ada stub-nya, jadi
      // kalau masih dipanggil test akan gagal dengan MissingStubError.
      verifyNoMoreInteractions(repository);
    });

    test('menjumlahkan total pemasukan & pengeluaran dari per kategori',
        () async {
      when(
        () => repository.getTotalsByCategory(startDate: start, endDate: end),
      ).thenAnswer(
        (_) async => {
          'Makanan': const TransactionTotals(expense: 300),
          'Transport': const TransactionTotals(expense: 200),
          'Gaji': const TransactionTotals(income: 1000),
        },
      );

      final summary = await getSummary(startDate: start, endDate: end);

      expect(summary.totalIncome, 1000);
      expect(summary.totalExpense, 500);
      expect(summary.balance, 500);
      expect(summary.expenseByCategory, {'Makanan': 300, 'Transport': 200});
    });

    test('kategori tanpa pengeluaran tidak masuk distribusi', () async {
      when(
        () => repository.getTotalsByCategory(startDate: start, endDate: end),
      ).thenAnswer(
        (_) async => {
          'Bonus': const TransactionTotals(income: 400),
          'Makanan': const TransactionTotals(expense: 100, income: 50),
        },
      );

      final summary = await getSummary(startDate: start, endDate: end);

      expect(summary.expenseByCategory, {'Makanan': 100});
      expect(summary.totalIncome, 450);
      expect(summary.totalExpense, 100);
    });

    test('rentang kosong menghasilkan nol', () async {
      when(
        () => repository.getTotalsByCategory(startDate: start, endDate: end),
      ).thenAnswer((_) async => {});

      final summary = await getSummary(startDate: start, endDate: end);

      expect(summary.totalIncome, 0);
      expect(summary.totalExpense, 0);
      expect(summary.balance, 0);
      expect(summary.expenseByCategory, isEmpty);
    });

    test('FinancialSummary dibandingkan berdasarkan nilai', () async {
      when(
        () => repository.getTotalsByCategory(startDate: start, endDate: end),
      ).thenAnswer(
        (_) async => {'Makanan': const TransactionTotals(expense: 300)},
      );

      final first = await getSummary(startDate: start, endDate: end);
      final second = await getSummary(startDate: start, endDate: end);

      expect(first, equals(second));
      expect(first, isNot(same(second)));
    });
  });
}
