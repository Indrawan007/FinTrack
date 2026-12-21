import 'package:fintrack/domain/entities/budget_entity.dart';
import 'package:fintrack/domain/repositories/budget_repository.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockBudgetRepository extends Mock implements BudgetRepository {}

class MockTransactionRepository extends Mock implements TransactionRepository {}

void main() {
  late MockBudgetRepository budgetRepo;
  late MockTransactionRepository transactionRepo;
  late ManageBudget manageBudget;

  final startDate = DateTime(2026, 3, 1);
  final endDate = DateTime(2026, 3, 31, 23, 59, 59);

  BudgetEntity budgetWith({
    String? categoryName = 'Makanan',
    double limit = 1000000,
    double spent = 0,
  }) {
    return BudgetEntity(
      id: 'budget-1',
      categoryId: 'cat-1',
      categoryName: categoryName,
      limitAmount: limit,
      spentAmount: spent,
      startDate: startDate,
      endDate: endDate,
      createdAt: DateTime(2026, 3, 1),
    );
  }

  setUp(() {
    budgetRepo = MockBudgetRepository();
    transactionRepo = MockTransactionRepository();
    manageBudget = ManageBudget(
      budgetRepository: budgetRepo,
      transactionRepository: transactionRepo,
    );
  });

  group('ManageBudget.saveBudget (validasi)', () {
    test('menolak limit 0 atau negatif', () async {
      await expectLater(
        manageBudget.saveBudget(budgetWith(limit: 0)),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('menolak tanggal akhir sebelum tanggal mulai', () async {
      final invalid = BudgetEntity(
        id: 'budget-2',
        categoryId: 'cat-1',
        categoryName: 'Makanan',
        limitAmount: 100000,
        startDate: endDate,
        endDate: startDate,
        createdAt: DateTime(2026, 3, 1),
      );

      await expectLater(
        manageBudget.saveBudget(invalid),
        throwsA(isA<ArgumentError>()),
      );
    });

    test('budget valid diteruskan ke repository', () async {
      // BudgetEntity adalah Equatable, jadi argumen konkret bisa dipakai
      // tanpa matcher `any()` (tidak perlu registerFallbackValue).
      final budget = budgetWith();

      when(() => budgetRepo.getBudgetById('budget-1'))
          .thenAnswer((_) async => null);
      when(() => budgetRepo.addBudget(budget)).thenAnswer((_) async {});

      await manageBudget.saveBudget(budget);

      verify(() => budgetRepo.addBudget(budget)).called(1);
    });
  });

  group('ManageBudget.getActiveBudgetsWithUsage', () {
    test('mengisi spentAmount dari pengeluaran per kategori', () async {
      when(() => budgetRepo.getActiveBudgets())
          .thenAnswer((_) async => [budgetWith()]);
      when(
        () => transactionRepo.getExpenseByCategory(
          startDate: startDate,
          endDate: endDate,
        ),
      ).thenAnswer((_) async => {'Makanan': 250000});

      final result = await manageBudget.getActiveBudgetsWithUsage();

      expect(result, hasLength(1));
      expect(result.single.spentAmount, 250000);
      expect(result.single.remainingAmount, 750000);
      expect(result.single.isOverBudget, isFalse);
    });

    test('kategori tanpa transaksi dihitung 0, bukan error', () async {
      when(() => budgetRepo.getActiveBudgets())
          .thenAnswer((_) async => [budgetWith(categoryName: 'Transportasi')]);
      when(
        () => transactionRepo.getExpenseByCategory(
          startDate: startDate,
          endDate: endDate,
        ),
      ).thenAnswer((_) async => {'Makanan': 250000});

      final result = await manageBudget.getActiveBudgetsWithUsage();

      expect(result.single.spentAmount, 0);
    });

    test('budget tanpa kategori tidak dihitung sebagai over budget', () async {
      when(() => budgetRepo.getActiveBudgets())
          .thenAnswer((_) async => [budgetWith(categoryName: null)]);
      when(
        () => transactionRepo.getExpenseByCategory(
          startDate: startDate,
          endDate: endDate,
        ),
      ).thenAnswer((_) async => {'Makanan': 250000});

      final result = await manageBudget.getActiveBudgetsWithUsage();

      expect(result.single.spentAmount, 0);
    });
  });
}
