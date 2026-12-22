import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:fintrack/domain/entities/transaction_totals.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';
import 'package:fintrack/domain/usecases/get_transaction.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockTransactionRepository extends Mock implements TransactionRepository {}

/// Total untuk stub `getTotals` — dipakai agar baris stub tetap pendek.
TransactionTotals totals({int income = 0, int expense = 0}) =>
    TransactionTotals(income: income, expense: expense);

TransactionEntity transaction(String id, int amount) {
  return TransactionEntity(
    id: id,
    amount: amount,
    type: TransactionType.expense,
    categoryId: 'cat-1',
    categoryName: 'Makanan',
    note: '',
    date: DateTime(2026, 3, 5),
    createdAt: DateTime(2026, 3, 5),
  );
}

void main() {
  late MockTransactionRepository repository;
  late GetTransactions getTransactions;

  final start = DateTime(2026, 3, 1);
  final end = DateTime(2026, 3, 31, 23, 59, 59);

  setUp(() {
    repository = MockTransactionRepository();
    getTransactions = GetTransactions(repository);
  });

  group('GetTransactions (pagination)', () {
    test('mengambil limit+1 baris untuk mendeteksi halaman berikutnya',
        () async {
      when(
        () => repository.getTransactions(
          startDate: start,
          endDate: end,
          type: null,
          limit: 3,
          offset: null,
        ),
      ).thenAnswer((_) async => [
            transaction('1', 100),
            transaction('2', 200),
            transaction('3', 300),
          ]);

      when(() => repository.getTotals(startDate: start, endDate: end))
          .thenAnswer((_) async => totals(income: 500, expense: 200));

      final page = await getTransactions(
        startDate: start,
        endDate: end,
        limit: 2,
      );

      expect(page.transactions, hasLength(2));
      expect(page.transactions.map((tx) => tx.id), ['1', '2']);
      expect(page.hasMore, isTrue);
      expect(page.totalIncome, 500);
      expect(page.totalExpense, 200);
      expect(page.balance, 300);

      // Satu query agregat, bukan dua (audit E16).
      verify(() => repository.getTotals(startDate: start, endDate: end))
          .called(1);
      verifyNever(() => repository.getTotalIncome(
            startDate: start,
            endDate: end,
          ));

      verify(
        () => repository.getTransactions(
          startDate: start,
          endDate: end,
          type: null,
          limit: 3,
          offset: null,
        ),
      ).called(1);
    });

    test('tanpa limit, semua baris dimuat dan hasMore false', () async {
      when(
        () => repository.getTransactions(
          startDate: start,
          endDate: end,
          type: null,
          limit: null,
          offset: null,
        ),
      ).thenAnswer((_) async => [transaction('1', 100)]);

      when(() => repository.getTotals(startDate: start, endDate: end))
          .thenAnswer((_) async => totals(income: 100));

      final page = await getTransactions(startDate: start, endDate: end);

      expect(page.transactions, hasLength(1));
      expect(page.hasMore, isFalse);
    });

    test('tepat sejumlah limit dianggap tidak ada halaman lagi', () async {
      when(
        () => repository.getTransactions(
          startDate: start,
          endDate: end,
          type: null,
          limit: 3,
          offset: null,
        ),
      ).thenAnswer((_) async => [
            transaction('1', 100),
            transaction('2', 200),
          ]);

      when(() => repository.getTotals(startDate: start, endDate: end))
          .thenAnswer((_) async => totals(income: 300));

      final page = await getTransactions(
        startDate: start,
        endDate: end,
        limit: 2,
      );

      expect(page.transactions, hasLength(2));
      expect(page.hasMore, isFalse);
    });

    test('tanpa rentang tanggal, total tidak dihitung', () async {
      when(
        () => repository.getTransactions(
          startDate: null,
          endDate: null,
          type: null,
          limit: null,
          offset: null,
        ),
      ).thenAnswer((_) async => [transaction('1', 100)]);

      final page = await getTransactions();

      expect(page.transactions, hasLength(1));
      // Total 0 sekaligus membuktikan query agregasi tidak dipanggil:
      // tidak ada stub untuk getTotals, jadi pemanggilan akan melempar
      // MissingStubError.
      expect(page.totalIncome, 0);
      expect(page.totalExpense, 0);
    });
  });
}
