import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:fintrack/domain/entities/transaction_page.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:fintrack/domain/usecases/delete_transaction.dart';
import 'package:fintrack/domain/usecases/get_transaction.dart';
import 'package:fintrack/domain/usecases/update_transaction.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:fintrack/presentation/pages/home/widgets/empty_transaction_placeholder.dart';
import 'package:fintrack/presentation/pages/home/widgets/error_placeholder.dart';
import 'package:fintrack/presentation/pages/home/widgets/home_transaction_list.dart';
import 'package:fintrack/presentation/pages/home/widgets/see_all_transactions_card.dart';
import 'package:fintrack/presentation/widgets/transaction_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TransactionEntity transaction(String id, {int amount = 25000}) {
  return TransactionEntity(
    id: id,
    amount: amount,
    type: TransactionType.expense,
    categoryId: 'cat-food',
    categoryName: 'Makanan',
    categoryIcon: 'restaurant',
    note: 'catatan $id',
    date: DateTime(2024, 5, 1, 10),
    createdAt: DateTime(2024, 5, 1, 9),
  );
}

class _FakeGetTransactions implements GetTransactions {
  _FakeGetTransactions(this.transactions);

  List<TransactionEntity> transactions;
  int calls = 0;

  @override
  Future<TransactionPage> call({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    int? limit,
    int? offset,
  }) async {
    calls++;
    return TransactionPage(transactions: transactions, hasMore: false);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeDeleteTransaction implements DeleteTransaction {
  final List<String> deleted = [];

  @override
  Future<void> call(String id) async => deleted.add(id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FakeGetTransactions getTransactions;
  late _FakeDeleteTransaction deleteTransaction;
  late TransactionCubit cubit;

  setUp(() {
    getTransactions = _FakeGetTransactions([transaction('t1')]);
    deleteTransaction = _FakeDeleteTransaction();
    cubit = TransactionCubit(
      getTransactions: getTransactions,
      addTransaction: _NoopAddTransaction(),
      updateTransaction: _NoopUpdateTransaction(),
      deleteTransaction: deleteTransaction,
    );
  });

  tearDown(() async {
    await cubit.close();
  });

  Future<void> pumpList(
    WidgetTester tester, {
    required TransactionState state,
    int maxTransactions = 5,
    VoidCallback? onSeeAllTap,
    ThemeData? theme,
    bool settle = true,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: HomeTransactionList(
            transactionCubit: cubit,
            state: state,
            maxTransactions: maxTransactions,
            onSeeAllTap: onSeeAllTap ?? () {},
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  testWidgets('state awal dan loading menampilkan indikator', (tester) async {
    // Indikator berputar terus, jadi `pumpAndSettle` tidak akan pernah selesai.
    await pumpList(
      tester,
      state: const TransactionInitial(),
      settle: false,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await pumpList(
      tester,
      state: const TransactionLoading(),
      settle: false,
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('state error menampilkan pesan dan tombol coba lagi',
      (tester) async {
    await pumpList(tester, state: const TransactionError('db terkunci'));

    expect(find.byType(ErrorPlaceholder), findsOneWidget);
    expect(find.text('db terkunci'), findsOneWidget);

    await tester.tap(find.text(AppStrings.retry));
    await tester.pumpAndSettle();

    expect(getTransactions.calls, 1);
  });

  testWidgets('daftar kosong menampilkan placeholder', (tester) async {
    await pumpList(
      tester,
      state: const TransactionLoaded(transactions: []),
    );

    expect(find.byType(EmptyTransactionPlaceholder), findsOneWidget);
    expect(find.byType(TransactionCard), findsNothing);
    expect(find.byType(SeeAllTransactionsCard), findsNothing);
  });

  testWidgets('menampilkan maksimal maxTransactions kartu', (tester) async {
    await pumpList(
      tester,
      state: TransactionLoaded(
        transactions: [
          transaction('t1'),
          transaction('t2'),
          transaction('t3'),
        ],
      ),
      maxTransactions: 2,
    );

    expect(find.byType(TransactionCard), findsNWidgets(2));
    // Satu transaksi tersisa → kartu "Lihat Semua" muncul.
    expect(find.byType(SeeAllTransactionsCard), findsOneWidget);
    expect(find.text(AppStrings.seeOtherTransactions(1)), findsOneWidget);
  });

  testWidgets('kartu Lihat Semua tidak muncul bila semua sudah tampil',
      (tester) async {
    await pumpList(
      tester,
      state: TransactionLoaded(
        transactions: [transaction('t1'), transaction('t2')],
      ),
      maxTransactions: 2,
    );

    expect(find.byType(TransactionCard), findsNWidgets(2));
    expect(find.byType(SeeAllTransactionsCard), findsNothing);
  });

  testWidgets('kartu Lihat Semua memanggil onSeeAllTap', (tester) async {
    var tapped = 0;
    await pumpList(
      tester,
      state: TransactionLoaded(
        transactions: [transaction('t1'), transaction('t2')],
      ),
      maxTransactions: 1,
      onSeeAllTap: () => tapped++,
    );

    await tester.tap(find.byType(SeeAllTransactionsCard));
    await tester.pumpAndSettle();

    expect(tapped, 1);
  });

  testWidgets('geser kartu lalu konfirmasi menghapus transaksi',
      (tester) async {
    await pumpList(
      tester,
      state: TransactionLoaded(transactions: [transaction('t1')]),
    );

    await tester.drag(find.byType(TransactionCard), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_rounded).last);
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.confirmDelete), findsOneWidget);

    await tester.tap(find.text(AppStrings.delete));
    await tester.pumpAndSettle();

    expect(deleteTransaction.deleted, ['t1']);
    expect(find.text(AppStrings.transactionDeleted), findsOneWidget);
  });

  testWidgets('membatalkan konfirmasi tidak menghapus transaksi',
      (tester) async {
    await pumpList(
      tester,
      state: TransactionLoaded(transactions: [transaction('t1')]),
    );

    await tester.drag(find.byType(TransactionCard), const Offset(-300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_rounded).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.cancel));
    await tester.pumpAndSettle();

    expect(deleteTransaction.deleted, isEmpty);
    expect(find.byType(TransactionCard), findsOneWidget);
  });

  testWidgets('tampil normal di tema gelap', (tester) async {
    await pumpList(
      tester,
      state: TransactionLoaded(transactions: [transaction('t1')]),
      theme: ThemeData.dark(),
    );

    expect(find.byType(TransactionCard), findsOneWidget);
  });
}

class _NoopAddTransaction implements AddTransaction {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoopUpdateTransaction implements UpdateTransaction {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
