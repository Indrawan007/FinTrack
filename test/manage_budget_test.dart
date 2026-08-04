import 'package:fintrack/domain/repositories/budget_repository.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../lib/domain/entites/budget_entity.dart';

class MockBudgetRepository extends Mock implements BudgetRepository {}

class MockTransactionRepository extends Mock implements TransactionRepository {}

void main() {
  late ManageBudget useCase;
  late MockBudgetRepository mockBudgetRepo;
  late MockTransactionRepository mockTransactionRepo;

  final now = DateTime.now();

  final testBudget = BudgetEntity(
    id: 'budget-001',
    categoryId: 'cat-001',
    categoryName: 'Makanan',
    limitAmount: 1500000,
    month: now.month,
    year: now.year,
    createdAt: now,
  );

  setUp(() {
    mockBudgetRepo = MockBudgetRepository();
    mockTransactionRepo = MockTransactionRepository();

    useCase = ManageBudget(
      budgetRepository: mockBudgetRepo,
      transactionRepository: mockTransactionRepo,
    );

    registerFallbackValue(testBudget);
  });

  group('ManageBudget UseCase', () {
    // ── getBudgetsWithUsage ─────────────────────────────────

    test(
      'getBudgetsWithUsage: should combine budget limit '
      'with actual expense from transactions',
      () async {
        // Arrange
        when(() => mockBudgetRepo.getBudgets(
              month: any(named: 'month'),
              year: any(named: 'year'),
            )).thenAnswer((_) async => [testBudget]);

        when(() => mockTransactionRepo.getExpenseByCategory(
              startDate: any(named: 'startDate'),
              endDate: any(named: 'endDate'),
            )).thenAnswer((_) async => {'Makanan': 900000});

        // Act
        final result = await useCase.getBudgetsWithUsage(
          month: now.month,
          year: now.year,
        );

        // Assert
        expect(result.length, 1);
        expect(result.first.limitAmount, 1500000);
        expect(result.first.spentAmount, 900000);
        expect(result.first.remainingAmount, 600000);
        expect(result.first.isOverBudget, false);
        expect(result.first.isNearLimit, false);
      },
    );

    test(
      'getBudgetsWithUsage: isOverBudget should be true '
      'when spent > limit',
      () async {
        // Arrange
        when(() => mockBudgetRepo.getBudgets(
              month: any(named: 'month'),
              year: any(named: 'year'),
            )).thenAnswer((_) async => [testBudget]);

        // Pengeluaran melebihi limit
        when(() => mockTransactionRepo.getExpenseByCategory(
              startDate: any(named: 'startDate'),
              endDate: any(named: 'endDate'),
            )).thenAnswer((_) async => {'Makanan': 2000000});

        // Act
        final result = await useCase.getBudgetsWithUsage(
          month: now.month,
          year: now.year,
        );

        // Assert
        expect(result.first.isOverBudget, true);
        expect(result.first.spentAmount, 2000000);
      },
    );

    test(
      'getBudgetsWithUsage: isNearLimit should be true '
      'when usage >= 80%',
      () async {
        // Arrange
        when(() => mockBudgetRepo.getBudgets(
              month: any(named: 'month'),
              year: any(named: 'year'),
            )).thenAnswer((_) async => [testBudget]);

        // 80% dari 1.500.000 = 1.200.000
        when(() => mockTransactionRepo.getExpenseByCategory(
              startDate: any(named: 'startDate'),
              endDate: any(named: 'endDate'),
            )).thenAnswer((_) async => {'Makanan': 1200000});

        // Act
        final result = await useCase.getBudgetsWithUsage(
          month: now.month,
          year: now.year,
        );

        // Assert
        expect(result.first.isNearLimit, true);
        expect(result.first.isOverBudget, false);
        expect(result.first.usagePercentage, 0.8);
      },
    );

    // ── saveBudget ──────────────────────────────────────────

    test(
      'saveBudget: should call addBudget '
      'when no existing budget found',
      () async {
        // Arrange - tidak ada budget existing
        when(() => mockBudgetRepo.getBudgetByCategory(
              categoryId: any(named: 'categoryId'),
              month: any(named: 'month'),
              year: any(named: 'year'),
            )).thenAnswer((_) async => null);

        when(() => mockBudgetRepo.addBudget(any())).thenAnswer((_) async {});

        // Act
        await useCase.saveBudget(testBudget);

        // Assert
        verify(() => mockBudgetRepo.addBudget(any())).called(1);
        verifyNever(() => mockBudgetRepo.updateBudget(any()));
      },
    );

    test(
      'saveBudget: should call updateBudget '
      'when existing budget found',
      () async {
        // Arrange - ada budget existing
        when(() => mockBudgetRepo.getBudgetByCategory(
              categoryId: any(named: 'categoryId'),
              month: any(named: 'month'),
              year: any(named: 'year'),
            )).thenAnswer((_) async => testBudget);

        when(() => mockBudgetRepo.updateBudget(any())).thenAnswer((_) async {});

        // Act
        await useCase.saveBudget(testBudget);

        // Assert
        verify(() => mockBudgetRepo.updateBudget(any())).called(1);
        verifyNever(() => mockBudgetRepo.addBudget(any()));
      },
    );

    test(
      'saveBudget: should throw ArgumentError '
      'when limitAmount <= 0',
      () async {
        // Arrange
        final invalidBudget = testBudget.copyWith(limitAmount: 0);

        // Act & Assert
        expect(
          () => useCase.saveBudget(invalidBudget),
          throwsA(isA<ArgumentError>()),
        );

        verifyNever(() => mockBudgetRepo.addBudget(any()));
        verifyNever(() => mockBudgetRepo.updateBudget(any()));
      },
    );
  });
}
