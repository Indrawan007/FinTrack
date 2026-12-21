import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';
import 'package:fintrack/domain/usecases/update_transaction.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockTransactionRepository extends Mock implements TransactionRepository {}

TransactionEntity transaction({
  String id = 'tx-1',
  double amount = 25000,
  String categoryId = 'cat-1',
}) {
  return TransactionEntity(
    id: id,
    amount: amount,
    type: TransactionType.expense,
    categoryId: categoryId,
    categoryName: 'Makanan',
    note: 'Makan siang',
    date: DateTime(2026, 3, 5),
    createdAt: DateTime(2026, 3, 5, 8),
  );
}

void main() {
  late MockTransactionRepository repository;
  late UpdateTransaction updateTransaction;

  setUp(() {
    repository = MockTransactionRepository();
    updateTransaction = UpdateTransaction(repository);
  });

  group('UpdateTransaction', () {
    test('meneruskan transaksi valid ke repository', () async {
      final tx = transaction();
      when(() => repository.updateTransaction(tx)).thenAnswer((_) async {});

      await updateTransaction(tx);

      verify(() => repository.updateTransaction(tx)).called(1);
    });

    test('menolak transaksi tanpa id', () async {
      final tx = transaction(id: '');

      expect(
        () => updateTransaction(tx),
        throwsA(isA<ArgumentError>()),
      );
      verifyNever(() => repository.updateTransaction(tx));
    });

    test('menolak nominal nol atau negatif', () async {
      final zero = transaction(amount: 0);
      final negative = transaction(amount: -5000);

      expect(() => updateTransaction(zero), throwsA(isA<ArgumentError>()));
      expect(() => updateTransaction(negative), throwsA(isA<ArgumentError>()));

      verifyNever(() => repository.updateTransaction(zero));
      verifyNever(() => repository.updateTransaction(negative));
    });

    test('menolak transaksi tanpa kategori', () async {
      final tx = transaction(categoryId: '');

      expect(
        () => updateTransaction(tx),
        throwsA(isA<ArgumentError>()),
      );
      verifyNever(() => repository.updateTransaction(tx));
    });
  });
}
