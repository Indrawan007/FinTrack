import 'package:fintrack/domain/entities/budget_entity.dart';
import 'package:fintrack/domain/entities/transaction_totals.dart';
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
    String categoryId = 'cat-1',
    String? categoryName = 'Makanan',
    int limit = 1000000,
    int spent = 0,
  }) {
    return BudgetEntity(
      id: 'budget-1',
      categoryId: categoryId,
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
      final normalized = ManageBudget.normalizeRange(budget);

      when(() => budgetRepo.getBudgetById('budget-1'))
          .thenAnswer((_) async => null);
      when(() => budgetRepo.addBudget(normalized)).thenAnswer((_) async {});

      await manageBudget.saveBudget(budget);

      verify(() => budgetRepo.addBudget(normalized)).called(1);
    });
  });

  group('ManageBudget.getActiveBudgetsWithUsage', () {
    /// Stub pengeluaran harian per kategori untuk rentang [startDate]-[endDate].
    void stubDailyExpenses(List<CategoryDailyExpense> expenses) {
      when(
        () => transactionRepo.getExpenseByCategoryPerDay(
          startDate: startDate,
          endDate: endDate,
        ),
      ).thenAnswer((_) async => expenses);
    }

    test('mengisi spentAmount dari pengeluaran per kategori', () async {
      when(() => budgetRepo.getActiveBudgets())
          .thenAnswer((_) async => [budgetWith()]);
      stubDailyExpenses([
        CategoryDailyExpense(
          categoryId: 'cat-1',
          categoryName: 'Makanan',
          day: DateTime(2026, 3, 5),
          amount: 250000,
        ),
      ]);

      final result = await manageBudget.getActiveBudgetsWithUsage();

      expect(result, hasLength(1));
      expect(result.single.spentAmount, 250000);
      expect(result.single.remainingAmount, 750000);
      expect(result.single.isOverBudget, isFalse);
    });

    test('kategori tanpa transaksi dihitung 0, bukan error', () async {
      when(() => budgetRepo.getActiveBudgets()).thenAnswer(
        (_) async => [
          budgetWith(categoryId: 'cat-2', categoryName: 'Transportasi'),
        ],
      );
      stubDailyExpenses([
        CategoryDailyExpense(
          categoryId: 'cat-1',
          categoryName: 'Makanan',
          day: DateTime(2026, 3, 5),
          amount: 250000,
        ),
      ]);

      final result = await manageBudget.getActiveBudgetsWithUsage();

      expect(result.single.spentAmount, 0);
    });

    test('pemakaian dicocokkan per categoryId, bukan nama kategori', () async {
      // Dua kategori berbeda bisa bernama sama (mis. "Lainnya"). Pengeluaran
      // milik cat-2 tidak boleh ikut terhitung di anggaran cat-1.
      when(() => budgetRepo.getActiveBudgets()).thenAnswer(
        (_) async => [
          budgetWith(categoryId: 'cat-1', categoryName: 'Lainnya'),
        ],
      );
      stubDailyExpenses([
        CategoryDailyExpense(
          categoryId: 'cat-1',
          categoryName: 'Lainnya',
          day: DateTime(2026, 3, 5),
          amount: 40000,
        ),
        CategoryDailyExpense(
          categoryId: 'cat-2',
          categoryName: 'Lainnya',
          day: DateTime(2026, 3, 6),
          amount: 90000,
        ),
      ]);

      final result = await manageBudget.getActiveBudgetsWithUsage();

      expect(result.single.spentAmount, 40000);
    });

    test('pengeluaran tanpa kategori (id null) diabaikan', () async {
      when(() => budgetRepo.getActiveBudgets())
          .thenAnswer((_) async => [budgetWith()]);
      stubDailyExpenses([
        CategoryDailyExpense(
          categoryId: null,
          categoryName: 'Lainnya',
          day: DateTime(2026, 3, 5),
          amount: 250000,
        ),
      ]);

      final result = await manageBudget.getActiveBudgetsWithUsage();

      expect(result.single.spentAmount, 0);
    });

    test('budget kosong tidak memicu query transaksi', () async {
      when(() => budgetRepo.getActiveBudgets()).thenAnswer((_) async => []);

      final result = await manageBudget.getActiveBudgetsWithUsage();

      // Tidak ada stub untuk query pengeluaran: kalau tetap dipanggil,
      // mocktail akan melempar MissingStubError.
      expect(result, isEmpty);
    });

    test('beberapa budget: satu query, rentang tiap budget difilter', () async {
      final earlyBudget = BudgetEntity(
        id: 'budget-early',
        categoryId: 'cat-makanan',
        categoryName: 'Makanan',
        limitAmount: 1000000,
        startDate: DateTime(2026, 3, 1),
        endDate: DateTime(2026, 3, 10, 23, 59, 59),
        createdAt: DateTime(2026, 3, 1),
      );
      final lateBudget = BudgetEntity(
        id: 'budget-late',
        categoryId: 'cat-transport',
        categoryName: 'Transportasi',
        limitAmount: 500000,
        startDate: DateTime(2026, 3, 11),
        endDate: DateTime(2026, 3, 20, 23, 59, 59),
        createdAt: DateTime(2026, 3, 1),
      );

      when(() => budgetRepo.getActiveBudgets())
          .thenAnswer((_) async => [earlyBudget, lateBudget]);

      when(
        () => transactionRepo.getExpenseByCategoryPerDay(
          startDate: DateTime(2026, 3, 1),
          endDate: DateTime(2026, 3, 20, 23, 59, 59),
        ),
      ).thenAnswer((_) async => [
            CategoryDailyExpense(
              categoryId: 'cat-makanan',
              categoryName: 'Makanan',
              day: DateTime(2026, 3, 5),
              amount: 100000,
            ),
            // Di luar rentang budget Makanan → harus diabaikan.
            CategoryDailyExpense(
              categoryId: 'cat-makanan',
              categoryName: 'Makanan',
              day: DateTime(2026, 3, 15),
              amount: 50000,
            ),
            CategoryDailyExpense(
              categoryId: 'cat-transport',
              categoryName: 'Transportasi',
              day: DateTime(2026, 3, 12),
              amount: 75000,
            ),
            // Di luar rentang semua budget → diabaikan.
            CategoryDailyExpense(
              categoryId: 'cat-transport',
              categoryName: 'Transportasi',
              day: DateTime(2026, 3, 25),
              amount: 30000,
            ),
          ]);

      final result = await manageBudget.getActiveBudgetsWithUsage();

      expect(result, hasLength(2));
      expect(result[0].spentAmount, 100000);
      expect(result[1].spentAmount, 75000);

      // Kunci perbaikan N+1: hanya satu query agregasi.
      verify(
        () => transactionRepo.getExpenseByCategoryPerDay(
          startDate: DateTime(2026, 3, 1),
          endDate: DateTime(2026, 3, 20, 23, 59, 59),
        ),
      ).called(1);
    });
  });
}
