import 'package:bloc_test/bloc_test.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:fintrack/domain/usecases/delete_transaction.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../lib/domain/entites/transaction_entity.dart';
import '../lib/domain/usecases/get_transaction.dart';

// ── Mock Classes ──────────────────────────────────────────────
class MockGetTransactions extends Mock implements GetTransactions {}

class MockAddTransaction extends Mock implements AddTransaction {}

class MockDeleteTransaction extends Mock implements DeleteTransaction {}

void main() {
  late TransactionCubit cubit;
  late MockGetTransactions mockGetTransactions;
  late MockAddTransaction mockAddTransaction;
  late MockDeleteTransaction mockDeleteTransaction;

  // Dummy transactions
  final dummyTransactions = [
    TransactionEntity(
      id: 'tx-001',
      amount: 50000,
      type: TransactionType.expense,
      categoryId: 'cat-001',
      categoryName: 'Makanan',
      note: 'Makan siang',
      date: DateTime(2024, 1, 15),
      createdAt: DateTime(2024, 1, 15),
    ),
    TransactionEntity(
      id: 'tx-002',
      amount: 5000000,
      type: TransactionType.income,
      categoryId: 'cat-002',
      categoryName: 'Gaji',
      note: 'Gaji bulan Januari',
      date: DateTime(2024, 1, 1),
      createdAt: DateTime(2024, 1, 1),
    ),
  ];

  setUp(() {
    mockGetTransactions = MockGetTransactions();
    mockAddTransaction = MockAddTransaction();
    mockDeleteTransaction = MockDeleteTransaction();

    cubit = TransactionCubit(
      getTransactions: mockGetTransactions,
      addTransaction: mockAddTransaction,
      deleteTransaction: mockDeleteTransaction,
    );

    // Default fallback values
    registerFallbackValue(dummyTransactions.first);
  });

  tearDown(() => cubit.close());

  group('TransactionCubit', () {
    // ── Initial State ───────────────────────────────────────

    test('initial state should be TransactionInitial', () {
      expect(cubit.state, isA<TransactionInitial>());
    });

    // ── loadTransactions ────────────────────────────────────

    blocTest<TransactionCubit, TransactionState>(
      'loadTransactions: should emit [Loading, Loaded] '
      'when transactions are fetched successfully',
      build: () {
        when(() => mockGetTransactions(
              startDate: any(named: 'startDate'),
              endDate: any(named: 'endDate'),
              type: any(named: 'type'),
            )).thenAnswer((_) async => dummyTransactions);
        return cubit;
      },
      act: (cubit) => cubit.loadTransactions(),
      expect: () => [
        isA<TransactionLoading>(),
        isA<TransactionLoaded>(),
      ],
      verify: (_) {
        verify(() => mockGetTransactions(
              startDate: any(named: 'startDate'),
              endDate: any(named: 'endDate'),
              type: any(named: 'type'),
            )).called(1);
      },
    );

    blocTest<TransactionCubit, TransactionState>(
      'loadTransactions: should calculate correct totals',
      build: () {
        when(() => mockGetTransactions(
              startDate: any(named: 'startDate'),
              endDate: any(named: 'endDate'),
              type: any(named: 'type'),
            )).thenAnswer((_) async => dummyTransactions);
        return cubit;
      },
      act: (cubit) => cubit.loadTransactions(),
      expect: () => [
        isA<TransactionLoading>(),
        isA<TransactionLoaded>()
            .having(
              (s) => s.totalIncome,
              'totalIncome',
              5000000,
            )
            .having(
              (s) => s.totalExpense,
              'totalExpense',
              50000,
            )
            .having(
              (s) => s.balance,
              'balance',
              4950000,
            ),
      ],
    );

    blocTest<TransactionCubit, TransactionState>(
      'loadTransactions: should emit [Loading, Error] '
      'when repository throws exception',
      build: () {
        when(() => mockGetTransactions(
              startDate: any(named: 'startDate'),
              endDate: any(named: 'endDate'),
              type: any(named: 'type'),
            )).thenThrow(Exception('Connection error'));
        return cubit;
      },
      act: (cubit) => cubit.loadTransactions(),
      expect: () => [
        isA<TransactionLoading>(),
        isA<TransactionError>(),
      ],
    );

    // ── addNewTransaction ───────────────────────────────────

    blocTest<TransactionCubit, TransactionState>(
      'addNewTransaction: should call addTransaction '
      'and refresh the list',
      build: () {
        when(() => mockAddTransaction(any())).thenAnswer((_) async {});
        when(() => mockGetTransactions(
              startDate: any(named: 'startDate'),
              endDate: any(named: 'endDate'),
              type: any(named: 'type'),
            )).thenAnswer((_) async => dummyTransactions);
        return cubit;
      },
      act: (cubit) => cubit.addNewTransaction(dummyTransactions.first),
      expect: () => [
        isA<TransactionLoading>(),
        isA<TransactionLoaded>(),
      ],
      verify: (_) {
        // Harus memanggil add lalu get (refresh)
        verify(() => mockAddTransaction(any())).called(1);
        verify(() => mockGetTransactions(
              startDate: any(named: 'startDate'),
              endDate: any(named: 'endDate'),
              type: any(named: 'type'),
            )).called(1);
      },
    );

    // ── removeTransaction ───────────────────────────────────

    blocTest<TransactionCubit, TransactionState>(
      'removeTransaction: should call deleteTransaction '
      'and refresh the list',
      build: () {
        when(() => mockDeleteTransaction(any())).thenAnswer((_) async {});
        when(() => mockGetTransactions(
              startDate: any(named: 'startDate'),
              endDate: any(named: 'endDate'),
              type: any(named: 'type'),
            )).thenAnswer((_) async => []);
        return cubit;
      },
      act: (cubit) => cubit.removeTransaction('tx-001'),
      expect: () => [
        isA<TransactionLoading>(),
        isA<TransactionLoaded>().having(
          (s) => s.transactions,
          'transactions',
          isEmpty,
        ),
      ],
      verify: (_) {
        verify(() => mockDeleteTransaction('tx-001')).called(1);
      },
    );

    blocTest<TransactionCubit, TransactionState>(
      'removeTransaction: should emit Error '
      'when deleteTransaction throws',
      build: () {
        when(() => mockDeleteTransaction(any()))
            .thenThrow(Exception('Delete failed'));
        return cubit;
      },
      act: (cubit) => cubit.removeTransaction('tx-001'),
      expect: () => [isA<TransactionError>()],
    );
  });
}
