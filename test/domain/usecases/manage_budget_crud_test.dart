import 'package:fintrack/domain/entities/budget_entity.dart';
import 'package:fintrack/domain/entities/transaction_totals.dart';
import 'package:fintrack/domain/repositories/budget_repository.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockBudgetRepository extends Mock implements BudgetRepository {}

class MockTransactionRepository extends Mock implements TransactionRepository {}

/// Sisi tulis `ManageBudget`: pembuatan, pembaruan, hapus, arsip, dan
/// pembersihan budget kedaluwarsa.
void main() {
  late MockBudgetRepository budgetRepo;
  late MockTransactionRepository transactionRepo;
  late ManageBudget manageBudget;

  final startDate = DateTime(2026, 12, 1);
  final endDate = DateTime(2026, 12, 31);

  BudgetEntity budgetWith({
    String id = 'budget-1',
    String categoryId = 'cat-1',
    int limit = 1000000,
    DateTime? start,
    DateTime? end,
  }) {
    return BudgetEntity(
      id: id,
      categoryId: categoryId,
      categoryName: 'Makanan',
      limitAmount: limit,
      startDate: start ?? startDate,
      endDate: end ?? endDate,
      createdAt: DateTime(2026, 12, 1),
    );
  }

  setUpAll(() {
    registerFallbackValue(budgetWith());
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    budgetRepo = MockBudgetRepository();
    transactionRepo = MockTransactionRepository();
    manageBudget = ManageBudget(
      budgetRepository: budgetRepo,
      transactionRepository: transactionRepo,
    );
  });

  group('createBudget', () {
    test('membuat id & timestamp lalu menyimpan ke repository', () async {
      when(() => budgetRepo.getBudgetById(any())).thenAnswer((_) async => null);
      when(() => budgetRepo.addBudget(any())).thenAnswer((_) async {});

      final created = await manageBudget.createBudget(
        categoryId: 'cat-9',
        categoryName: 'Transportasi',
        limitAmount: 500000,
        startDate: startDate,
        endDate: endDate,
      );

      expect(created.id, isNotEmpty);
      expect(created.categoryId, 'cat-9');
      expect(created.categoryName, 'Transportasi');
      expect(created.limitAmount, 500000);
      expect(created.spentAmount, 0);
      expect(created.isArchived, isFalse);

      final captured = verify(() => budgetRepo.addBudget(captureAny()))
          .captured
          .single as BudgetEntity;
      expect(captured.id, created.id);
    });

    test('categoryName boleh kosong', () async {
      when(() => budgetRepo.getBudgetById(any())).thenAnswer((_) async => null);
      when(() => budgetRepo.addBudget(any())).thenAnswer((_) async {});

      final created = await manageBudget.createBudget(
        categoryId: 'cat-9',
        limitAmount: 250000,
        startDate: startDate,
        endDate: endDate,
      );

      expect(created.categoryName, isNull);
    });
  });

  group('updateBudget', () {
    test('memperbarui limit & rentang tanggal budget yang ada', () async {
      final existing = budgetWith();
      when(() => budgetRepo.getBudgetById('budget-1'))
          .thenAnswer((_) async => existing);
      when(() => budgetRepo.updateBudget(any())).thenAnswer((_) async {});

      final updated = await manageBudget.updateBudget(
        existing,
        limitAmount: 750000,
        startDate: DateTime(2026, 12, 5),
        endDate: DateTime(2027, 1, 5),
      );

      expect(updated.limitAmount, 750000);
      expect(updated.startDate, DateTime(2026, 12, 5));
      // Tanggal dari date picker (tanpa jam) dinormalkan ke akhir hari supaya
      // periode tidak berakhir di awal hari terakhirnya.
      expect(updated.endDate, DateTime(2027, 1, 5, 23, 59, 59, 999));
      // Field lain tidak ikut berubah.
      expect(updated.id, existing.id);
      expect(updated.categoryId, existing.categoryId);

      verify(() => budgetRepo.updateBudget(any())).called(1);
      verifyNever(() => budgetRepo.addBudget(any()));
    });

    test('menolak limit tidak valid tanpa menyentuh repository', () async {
      await expectLater(
        manageBudget.updateBudget(
          budgetWith(),
          limitAmount: -1,
          startDate: startDate,
          endDate: endDate,
        ),
        throwsA(isA<ArgumentError>()),
      );
      verifyNever(() => budgetRepo.updateBudget(any()));
    });
  });

  group('normalizeRange', () {
    test('menggeser awal hari dan akhir hari ke batas periode', () {
      final normalized = ManageBudget.normalizeRange(
        budgetWith(
          start: DateTime(2026, 12, 1, 14, 30),
          end: DateTime(2026, 12, 31),
        ),
      );

      expect(normalized.startDate, DateTime(2026, 12, 1));
      expect(normalized.endDate, DateTime(2026, 12, 31, 23, 59, 59, 999));
    });

    test('tidak mengubah budget yang sudah di batas periode', () {
      final already = budgetWith(
        start: DateTime(2026, 12, 1),
        end: DateTime(2026, 12, 31, 23, 59, 59, 999),
      );

      expect(ManageBudget.normalizeRange(already), same(already));
    });

    test('saveBudget menyimpan rentang yang sudah dinormalkan', () async {
      when(() => budgetRepo.getBudgetById(any())).thenAnswer((_) async => null);
      when(() => budgetRepo.addBudget(any())).thenAnswer((_) async {});

      await manageBudget.saveBudget(budgetWith());

      final captured = verify(() => budgetRepo.addBudget(captureAny()))
          .captured
          .single as BudgetEntity;
      expect(captured.startDate, DateTime(2026, 12, 1));
      expect(captured.endDate, DateTime(2026, 12, 31, 23, 59, 59, 999));
    });
  });

  group('saveBudget', () {
    test('memakai jalur update saat budget sudah tersimpan', () async {
      final budget = budgetWith();
      // Yang dikirim ke repository adalah entitas yang sudah dinormalkan.
      final normalized = ManageBudget.normalizeRange(budget);
      when(() => budgetRepo.getBudgetById('budget-1'))
          .thenAnswer((_) async => budget);
      when(() => budgetRepo.updateBudget(normalized)).thenAnswer((_) async {});

      await manageBudget.saveBudget(budget);

      verify(() => budgetRepo.updateBudget(normalized)).called(1);
      verifyNever(() => budgetRepo.addBudget(any()));
    });
  });

  group('deleteBudget & archiveBudget', () {
    test('meneruskan penghapusan ke repository', () async {
      when(() => budgetRepo.deleteBudget('budget-1')).thenAnswer((_) async {});

      await manageBudget.deleteBudget('budget-1');

      verify(() => budgetRepo.deleteBudget('budget-1')).called(1);
    });

    test('meneruskan pengarsipan ke repository', () async {
      when(() => budgetRepo.archiveBudget('budget-1')).thenAnswer((_) async {});

      await manageBudget.archiveBudget('budget-1');

      verify(() => budgetRepo.archiveBudget('budget-1')).called(1);
    });
  });

  group('cleanupExpiredBudgets', () {
    test('mengarsipkan budget kedaluwarsa dan mengembalikan pemakaiannya',
        () async {
      final expired = budgetWith(id: 'budget-lama');
      when(() => budgetRepo.getExpiredBudgets())
          .thenAnswer((_) async => [expired]);
      when(
        () => transactionRepo.getExpenseByCategoryPerDay(
          startDate: startDate,
          endDate: endDate,
        ),
      ).thenAnswer(
        (_) async => [
          CategoryDailyExpense(
            categoryId: 'cat-1',
            categoryName: 'Makanan',
            day: DateTime(2026, 12, 10),
            amount: 120000,
          ),
        ],
      );
      when(() => budgetRepo.archiveBudget('budget-lama'))
          .thenAnswer((_) async {});

      final result = await manageBudget.cleanupExpiredBudgets();

      expect(result, hasLength(1));
      expect(result.single.id, 'budget-lama');
      expect(result.single.spentAmount, 120000);
      expect(result.single.remainingAmount, 880000);
      verify(() => budgetRepo.archiveBudget('budget-lama')).called(1);
    });

    test('tanpa budget kedaluwarsa tidak menyentuh repository arsip', () async {
      when(() => budgetRepo.getExpiredBudgets()).thenAnswer((_) async => []);

      final result = await manageBudget.cleanupExpiredBudgets();

      expect(result, isEmpty);
      verifyNever(() => budgetRepo.archiveBudget(any()));
    });
  });
}
