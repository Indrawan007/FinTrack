import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:fintrack/domain/entities/transaction_page.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:fintrack/domain/usecases/delete_transaction.dart';
import 'package:fintrack/domain/usecases/get_transaction.dart';
import 'package:fintrack/domain/usecases/update_transaction.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:flutter_test/flutter_test.dart';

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

/// Fake use case: mengembalikan halaman sesuai urutan pemanggilan.
class FakeGetTransactions implements GetTransactions {
  FakeGetTransactions(this.pages);

  final List<TransactionPage> pages;
  int calls = 0;

  /// Offset yang permintaannya ditahan sampai [gate] diselesaikan — dipakai
  /// untuk menguji pagination yang hasilnya datang setelah reload.
  int? gatedOffset;
  Completer<void>? gate;

  @override
  Future<TransactionPage> call({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    int? limit,
    int? offset,
  }) async {
    final index = calls < pages.length ? calls : pages.length - 1;
    calls++;

    if (gate != null && offset == gatedOffset) {
      await gate!.future;
    }
    return pages[index];
  }
}

class FakeAddTransaction implements AddTransaction {
  bool called = false;

  @override
  Future<void> call(TransactionEntity transaction) async {
    called = true;
  }
}

class FakeUpdateTransaction implements UpdateTransaction {
  TransactionEntity? updated;

  @override
  Future<void> call(TransactionEntity transaction) async {
    updated = transaction;
  }
}

class FakeDeleteTransaction implements DeleteTransaction {
  bool called = false;

  @override
  Future<void> call(String id) async {
    called = true;
  }
}

void main() {
  TransactionCubit buildCubit(
    List<TransactionPage> pages, {
    FakeUpdateTransaction? updateTransaction,
    FakeGetTransactions? getTransactions,
  }) {
    return TransactionCubit(
      getTransactions: getTransactions ?? FakeGetTransactions(pages),
      addTransaction: FakeAddTransaction(),
      updateTransaction: updateTransaction ?? FakeUpdateTransaction(),
      deleteTransaction: FakeDeleteTransaction(),
    );
  }

  final firstPage = TransactionPage(
    transactions: [transaction('1', 100), transaction('2', 200)],
    totalIncome: 500,
    totalExpense: 300,
    hasMore: true,
  );

  final secondPage = TransactionPage(
    transactions: [transaction('3', 300)],
    totalIncome: 500,
    totalExpense: 600,
    hasMore: false,
  );

  group('TransactionCubit.loadTransactions', () {
    blocTest<TransactionCubit, TransactionState>(
      'memuat halaman pertama beserta flag hasMore',
      build: () => buildCubit([firstPage]),
      act: (cubit) => cubit.loadTransactions(),
      expect: () => [
        isA<TransactionLoading>(),
        isA<TransactionLoaded>(),
      ],
      verify: (cubit) {
        final state = cubit.state as TransactionLoaded;

        expect(state.transactions, hasLength(2));
        expect(state.hasMore, isTrue);
        expect(state.isLoadingMore, isFalse);
        expect(state.totalIncome, 500);
        expect(state.balance, 200);
      },
    );
  });

  group('TransactionCubit.loadMore', () {
    blocTest<TransactionCubit, TransactionState>(
      'menambahkan halaman berikutnya ke daftar',
      build: () => buildCubit([firstPage, secondPage]),
      act: (cubit) async {
        await cubit.loadTransactions();
        await cubit.loadMore();
      },
      expect: () => [
        isA<TransactionLoading>(),
        isA<TransactionLoaded>(),
        isA<TransactionLoaded>(),
        isA<TransactionLoaded>(),
      ],
      verify: (cubit) {
        final state = cubit.state as TransactionLoaded;

        expect(state.transactions.map((tx) => tx.id), ['1', '2', '3']);
        expect(state.hasMore, isFalse);
        expect(state.isLoadingMore, isFalse);
        // Total mengikuti rentang, bukan jumlah baris yang dimuat.
        expect(state.totalIncome, 500);
        expect(state.totalExpense, 600);
      },
    );

    blocTest<TransactionCubit, TransactionState>(
      'diabaikan bila tidak ada halaman lagi',
      build: () => buildCubit([
        TransactionPage(
          transactions: [transaction('1', 100)],
          hasMore: false,
        ),
      ]),
      act: (cubit) async {
        await cubit.loadTransactions();
        await cubit.loadMore();
      },
      expect: () => [
        isA<TransactionLoading>(),
        isA<TransactionLoaded>(),
      ],
      verify: (cubit) {
        final state = cubit.state as TransactionLoaded;
        expect(state.transactions, hasLength(1));
      },
    );
  });

  group('TransactionCubit.reload', () {
    blocTest<TransactionCubit, TransactionState>(
      'tidak mengosongkan data yang sudah tampil saat memuat ulang',
      build: () => buildCubit([firstPage]),
      act: (cubit) async {
        await cubit.loadTransactions();
        await cubit.reload();
      },
      // Hanya ada satu `TransactionLoading` (pemuatan pertama). Reload
      // membiarkan daftar lama di layar supaya tidak berkedip jadi spinner.
      expect: () => [
        isA<TransactionLoading>(),
        isA<TransactionLoaded>(),
      ],
      verify: (cubit) {
        final state = cubit.state as TransactionLoaded;
        expect(state.transactions, hasLength(2));
      },
    );

    test('hasil loadMore yang basi dibuang bila reload terjadi duluan',
        () async {
      final reloadedPage = TransactionPage(
        transactions: [transaction('9', 900)],
        totalIncome: 500,
        totalExpense: 900,
        hasMore: true,
      );
      final getTransactions =
          FakeGetTransactions([firstPage, secondPage, reloadedPage])
            ..gatedOffset = 2
            ..gate = Completer<void>();
      final cubit = buildCubit(
        const [],
        getTransactions: getTransactions,
      );
      addTearDown(cubit.close);

      await cubit.loadTransactions();
      // Halaman kedua ditahan di tengah jalan.
      final loadMoreFuture = cubit.loadMore();
      await Future<void>.delayed(Duration.zero);

      // Reload datang lebih dulu dan mengganti seluruh daftar.
      await cubit.reload();

      // Hasil pagination yang telat tidak boleh menempel ke daftar baru.
      getTransactions.gate!.complete();
      await loadMoreFuture;

      final state = cubit.state as TransactionLoaded;
      expect(
        state.transactions.map((tx) => tx.id),
        ['9'],
        reason: 'halaman basi tidak boleh menimpa hasil reload',
      );
      expect(state.isLoadingMore, isFalse);
    });
  });

  group('TransactionCubit.editTransaction', () {
    test('meneruskan transaksi ke usecase update dan mengembalikan true',
        () async {
      final updateTransaction = FakeUpdateTransaction();
      final cubit = buildCubit(
        [firstPage],
        updateTransaction: updateTransaction,
      );
      addTearDown(cubit.close);

      await cubit.loadTransactions();
      final loaded = cubit.state as TransactionLoaded;
      final edited = loaded.transactions.first;

      final result = await cubit.editTransaction(edited);

      expect(result, isTrue);
      expect(updateTransaction.updated, same(edited));
    });
  });
}
