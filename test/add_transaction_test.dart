import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../lib/domain/entites/transaction_entity.dart';

/// Mock class untuk TransactionRepository.
class MockTransactionRepository extends Mock implements TransactionRepository {}

void main() {
  late AddTransaction useCase;
  late MockTransactionRepository mockRepository;

  // Data dummy untuk testing
  final validTransaction = TransactionEntity(
    id: 'test-id-001',
    amount: 50000,
    type: TransactionType.expense,
    categoryId: 'cat-001',
    categoryName: 'Makanan',
    note: 'Makan siang',
    date: DateTime(2024, 1, 15),
    createdAt: DateTime(2024, 1, 15, 12, 0),
  );

  setUp(() {
    mockRepository = MockTransactionRepository();
    useCase = AddTransaction(mockRepository);

    // Setup default behavior
    registerFallbackValue(validTransaction);
    when(() => mockRepository.addTransaction(any())).thenAnswer((_) async {});
  });

  group('AddTransaction UseCase', () {
    // ── Happy Path ─────────────────────────────────────────

    test(
      'should call repository.addTransaction '
      'when transaction is valid',
      () async {
        // Act
        await useCase(validTransaction);

        // Assert
        verify(() => mockRepository.addTransaction(validTransaction)).called(1);
        verifyNoMoreInteractions(mockRepository);
      },
    );

    test(
      'should succeed with minimum valid amount (0.01)',
      () async {
        // Arrange
        final minTransaction = validTransaction.copyWith(amount: 0.01);

        // Act
        await useCase(minTransaction);

        // Assert
        verify(() => mockRepository.addTransaction(minTransaction)).called(1);
      },
    );

    // ── Validation Errors ───────────────────────────────────

    test(
      'should throw ArgumentError '
      'when amount is zero',
      () async {
        // Arrange
        final zeroAmount = validTransaction.copyWith(amount: 0);

        // Act & Assert
        expect(
          () => useCase(zeroAmount),
          throwsA(
            isA<ArgumentError>().having(
              (e) => e.message,
              'message',
              contains('lebih dari 0'),
            ),
          ),
        );

        verifyNever(() => mockRepository.addTransaction(any()));
      },
    );

    test(
      'should throw ArgumentError '
      'when amount is negative',
      () async {
        // Arrange
        final negativeAmount = validTransaction.copyWith(amount: -100);

        // Act & Assert
        expect(
          () => useCase(negativeAmount),
          throwsA(isA<ArgumentError>()),
        );

        verifyNever(() => mockRepository.addTransaction(any()));
      },
    );

    test(
      'should throw ArgumentError '
      'when categoryId is empty',
      () async {
        // Arrange
        final noCategoryTx = validTransaction.copyWith(categoryId: '');

        // Act & Assert
        expect(
          () => useCase(noCategoryTx),
          throwsA(
            isA<ArgumentError>().having(
              (e) => e.message,
              'message',
              contains('Kategori'),
            ),
          ),
        );

        verifyNever(() => mockRepository.addTransaction(any()));
      },
    );

    // ── Repository Error Propagation ────────────────────────

    test(
      'should propagate exception from repository',
      () async {
        // Arrange
        when(() => mockRepository.addTransaction(any()))
            .thenThrow(Exception('Database error'));

        // Act & Assert
        expect(
          () => useCase(validTransaction),
          throwsA(isA<Exception>()),
        );
      },
    );
  });
}
