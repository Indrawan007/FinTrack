import 'package:bloc_test/bloc_test.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/entities/budget_entity.dart';
import 'package:fintrack/domain/entities/category_entity.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:fintrack/presentation/cubits/budget/budget_cubit.dart';
import 'package:fintrack/presentation/cubits/budget/budget_state.dart';
import 'package:flutter_test/flutter_test.dart';

/// Budget contoh dengan nominal rupiah utuh.
BudgetEntity budget({
  String id = 'budget-1',
  int limit = 1000000,
  int spent = 0,
  DateTime? endDate,
}) {
  final now = DateTime.now();
  return BudgetEntity(
    id: id,
    categoryId: 'cat-1',
    categoryName: 'Makanan',
    limitAmount: limit,
    spentAmount: spent,
    // Rentang mengapit "sekarang" supaya budget berstatus aktif.
    startDate: DateTime(now.year, now.month, now.day - 1),
    endDate: endDate ?? DateTime(now.year, now.month, now.day + 1),
    createdAt: now,
  );
}

CategoryEntity category() {
  return CategoryEntity(
    id: 'cat-1',
    name: 'Makanan',
    icon: 'restaurant',
    type: TransactionType.expense,
    createdAt: DateTime(2026, 3, 1),
  );
}

/// Fake usecase: tidak menyentuh database sama sekali.
class FakeManageBudget implements ManageBudget {
  FakeManageBudget({
    this.budgets = const [],
    this.expired = const [],
    this.loadError,
  });

  final List<BudgetEntity> budgets;
  final List<BudgetEntity> expired;

  /// Bila diisi, `getActiveBudgetsWithUsage` melempar error ini.
  final Object? loadError;

  int loadCalls = 0;
  int createCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;
  int? lastLimit;

  @override
  Future<List<BudgetEntity>> cleanupExpiredBudgets() async => expired;

  @override
  Future<List<BudgetEntity>> getActiveBudgetsWithUsage() async {
    loadCalls++;
    final error = loadError;
    if (error != null) throw error;
    return budgets;
  }

  @override
  Future<BudgetEntity> createBudget({
    required String categoryId,
    String? categoryName,
    required int limitAmount,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    createCalls++;
    lastLimit = limitAmount;
    return budget(limit: limitAmount);
  }

  @override
  Future<BudgetEntity> updateBudget(
    BudgetEntity existing, {
    required int limitAmount,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    updateCalls++;
    lastLimit = limitAmount;
    return existing.copyWith(
      limitAmount: limitAmount,
      startDate: startDate,
      endDate: endDate,
    );
  }

  @override
  Future<void> saveBudget(BudgetEntity budget) async {}

  @override
  Future<void> deleteBudget(String id) async {
    deleteCalls++;
  }

  @override
  Future<void> archiveBudget(String id) async {}
}

void main() {
  group('BudgetCubit.loadBudgets', () {
    blocTest<BudgetCubit, BudgetState>(
      'memuat budget aktif beserta yang baru expired',
      build: () => BudgetCubit(
        manageBudget: FakeManageBudget(
          budgets: [budget(spent: 500000)],
          expired: [budget(id: 'budget-lama')],
        ),
      ),
      act: (cubit) => cubit.loadBudgets(),
      expect: () => [
        isA<BudgetLoading>(),
        isA<BudgetLoaded>(),
      ],
      verify: (cubit) {
        final state = cubit.state as BudgetLoaded;

        expect(state.budgets, hasLength(1));
        expect(state.budgets.single.spentAmount, 500000);
        expect(state.recentlyExpired, hasLength(1));
        expect(state.nearLimitBudgets, isEmpty);
        expect(state.overBudgets, isEmpty);
      },
    );

    blocTest<BudgetCubit, BudgetState>(
      'error saat memuat menghasilkan BudgetError',
      build: () => BudgetCubit(
        manageBudget: FakeManageBudget(loadError: Exception('db rusak')),
      ),
      act: (cubit) => cubit.loadBudgets(),
      expect: () => [
        isA<BudgetLoading>(),
        isA<BudgetError>(),
      ],
    );
  });

  group('BudgetCubit.submitBudget', () {
    test('menyimpan anggaran baru dan mengembalikan true', () async {
      final manageBudget = FakeManageBudget();
      final cubit = BudgetCubit(manageBudget: manageBudget);
      addTearDown(cubit.close);

      final saved = await cubit.submitBudget(
        category: category(),
        limitAmount: 750000,
        startDate: DateTime(2026, 3, 1),
        endDate: DateTime(2026, 3, 31),
      );

      expect(saved, isTrue);
      expect(manageBudget.createCalls, 1);
      expect(manageBudget.lastLimit, 750000);
    });

    test('memperbarui anggaran yang sudah ada', () async {
      final manageBudget = FakeManageBudget();
      final cubit = BudgetCubit(manageBudget: manageBudget);
      addTearDown(cubit.close);

      final saved = await cubit.submitBudget(
        existing: budget(limit: 1000000),
        limitAmount: 1250000,
        startDate: DateTime(2026, 3, 1),
        endDate: DateTime(2026, 3, 31),
      );

      expect(saved, isTrue);
      expect(manageBudget.updateCalls, 1);
      expect(manageBudget.createCalls, 0);
      expect(manageBudget.lastLimit, 1250000);
    });

    test('gagal bila kategori belum dipilih untuk anggaran baru', () async {
      final manageBudget = FakeManageBudget();
      final cubit = BudgetCubit(manageBudget: manageBudget);
      addTearDown(cubit.close);

      final saved = await cubit.submitBudget(
        limitAmount: 200000,
        startDate: DateTime(2026, 3, 1),
        endDate: DateTime(2026, 3, 31),
      );

      expect(saved, isFalse);
      expect(manageBudget.createCalls, 0);
      expect(cubit.state, isA<BudgetError>());
    });
  });

  group('BudgetCubit.deleteBudget', () {
    test('meneruskan id ke usecase', () async {
      final manageBudget = FakeManageBudget();
      final cubit = BudgetCubit(manageBudget: manageBudget);
      addTearDown(cubit.close);

      await cubit.deleteBudget('budget-1');

      expect(manageBudget.deleteCalls, 1);
    });
  });
}
