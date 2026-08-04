import 'package:bloc_test/bloc_test.dart';
import 'package:fintrack/domain/usecases/manage_budget.dart';
import 'package:fintrack/presentation/cubits/budget/budget_cubit.dart';
import 'package:fintrack/presentation/cubits/budget/budget_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../lib/domain/entites/budget_entity.dart';

class MockManageBudget extends Mock implements ManageBudget {}

void main() {
  late BudgetCubit cubit;
  late MockManageBudget mockManageBudget;

  final now = DateTime.now();

  final testBudgets = [
    BudgetEntity(
      id: 'b-001',
      categoryId: 'cat-001',
      categoryName: 'Makanan',
      limitAmount: 1500000,
      spentAmount: 800000,
      month: now.month,
      year: now.year,
      createdAt: now,
    ),
    BudgetEntity(
      id: 'b-002',
      categoryId: 'cat-002',
      categoryName: 'Transportasi',
      limitAmount: 500000,
      spentAmount: 450000, // 90% → nearLimit
      month: now.month,
      year: now.year,
      createdAt: now,
    ),
    BudgetEntity(
      id: 'b-003',
      categoryId: 'cat-003',
      categoryName: 'Hiburan',
      limitAmount: 300000,
      spentAmount: 350000, // overBudget
      month: now.month,
      year: now.year,
      createdAt: now,
    ),
  ];

  setUp(() {
    mockManageBudget = MockManageBudget();
    cubit = BudgetCubit(manageBudget: mockManageBudget);

    registerFallbackValue(testBudgets.first);
  });

  tearDown(() => cubit.close());

  group('BudgetCubit', () {
    // ── Initial State ───────────────────────────────────────

    test('initial state should be BudgetInitial', () {
      expect(cubit.state, isA<BudgetInitial>());
    });

    // ── loadBudgets ─────────────────────────────────────────

    blocTest<BudgetCubit, BudgetState>(
      'loadBudgets: should emit [Loading, Loaded] on success',
      build: () {
        when(() => mockManageBudget.getBudgetsWithUsage(
              month: any(named: 'month'),
              year: any(named: 'year'),
            )).thenAnswer((_) async => testBudgets);
        return cubit;
      },
      act: (c) => c.loadBudgets(),
      expect: () => [
        isA<BudgetLoading>(),
        isA<BudgetLoaded>(),
      ],
    );

    blocTest<BudgetCubit, BudgetState>(
      'loadBudgets: should correctly identify overBudgets',
      build: () {
        when(() => mockManageBudget.getBudgetsWithUsage(
              month: any(named: 'month'),
              year: any(named: 'year'),
            )).thenAnswer((_) async => testBudgets);
        return cubit;
      },
      act: (c) => c.loadBudgets(),
      expect: () => [
        isA<BudgetLoading>(),
        isA<BudgetLoaded>().having(
          (s) => s.overBudgets.length,
          'overBudgets count',
          1, // hanya Hiburan yang over
        ),
      ],
    );

    blocTest<BudgetCubit, BudgetState>(
      'loadBudgets: should correctly identify nearLimitBudgets',
      build: () {
        when(() => mockManageBudget.getBudgetsWithUsage(
              month: any(named: 'month'),
              year: any(named: 'year'),
            )).thenAnswer((_) async => testBudgets);
        return cubit;
      },
      act: (c) => c.loadBudgets(),
      expect: () => [
        isA<BudgetLoading>(),
        isA<BudgetLoaded>().having(
          (s) => s.nearLimitBudgets.length,
          'nearLimit count',
          1, // hanya Transportasi yang nearLimit
        ),
      ],
    );

    blocTest<BudgetCubit, BudgetState>(
      'loadBudgets: should emit [Loading, Error] on failure',
      build: () {
        when(() => mockManageBudget.getBudgetsWithUsage(
              month: any(named: 'month'),
              year: any(named: 'year'),
            )).thenThrow(Exception('DB error'));
        return cubit;
      },
      act: (c) => c.loadBudgets(),
      expect: () => [
        isA<BudgetLoading>(),
        isA<BudgetError>(),
      ],
    );

    // ── saveBudget ──────────────────────────────────────────

    blocTest<BudgetCubit, BudgetState>(
      'saveBudget: should call manageBudget.saveBudget '
      'then reload',
      build: () {
        when(() => mockManageBudget.saveBudget(any())).thenAnswer((_) async {});
        when(() => mockManageBudget.getBudgetsWithUsage(
              month: any(named: 'month'),
              year: any(named: 'year'),
            )).thenAnswer((_) async => testBudgets);
        return cubit;
      },
      act: (c) => c.saveBudget(testBudgets.first),
      expect: () => [
        isA<BudgetLoading>(),
        isA<BudgetLoaded>(),
      ],
      verify: (_) {
        verify(() => mockManageBudget.saveBudget(any())).called(1);
        verify(() => mockManageBudget.getBudgetsWithUsage(
              month: any(named: 'month'),
              year: any(named: 'year'),
            )).called(1);
      },
    );

    // ── deleteBudget ────────────────────────────────────────

    blocTest<BudgetCubit, BudgetState>(
      'deleteBudget: should call delete then reload',
      build: () {
        when(() => mockManageBudget.deleteBudget(any()))
            .thenAnswer((_) async {});
        when(() => mockManageBudget.getBudgetsWithUsage(
              month: any(named: 'month'),
              year: any(named: 'year'),
            )).thenAnswer((_) async => []);
        return cubit;
      },
      act: (c) => c.deleteBudget('b-001'),
      expect: () => [
        isA<BudgetLoading>(),
        isA<BudgetLoaded>().having(
          (s) => s.budgets,
          'budgets',
          isEmpty,
        ),
      ],
      verify: (_) {
        verify(() => mockManageBudget.deleteBudget('b-001')).called(1);
      },
    );
  });
}
