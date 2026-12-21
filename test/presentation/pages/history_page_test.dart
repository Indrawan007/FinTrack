import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:fintrack/domain/entities/transaction_page.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:fintrack/domain/usecases/delete_transaction.dart';
import 'package:fintrack/domain/usecases/get_transaction.dart';
import 'package:fintrack/domain/usecases/update_transaction.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/pages/home/history/history_page.dart';
import 'package:fintrack/presentation/widgets/transaction_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

TransactionEntity transaction({
  required String id,
  required String note,
  int amount = 25000,
  DateTime? date,
}) {
  final when = date ?? DateTime(2026, 3, 5);
  return TransactionEntity(
    id: id,
    amount: amount,
    type: TransactionType.expense,
    categoryId: 'cat-1',
    categoryName: 'Makanan',
    categoryIcon: 'restaurant',
    note: note,
    date: when,
    createdAt: when,
  );
}

/// Fake use case daftar transaksi (dengan paginasi sederhana).
class _FakeGetTransactions implements GetTransactions {
  _FakeGetTransactions({
    this.transactions = const [],
    this.error,
  });

  final List<TransactionEntity> transactions;
  final Object? error;

  @override
  Future<TransactionPage> call({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    int? limit,
    int? offset,
  }) async {
    final failure = error;
    if (failure != null) throw failure;

    return TransactionPage(
      transactions: transactions,
      totalIncome: 0,
      totalExpense: transactions.fold(0, (sum, item) => sum + item.amount),
    );
  }
}

class _FakeAddTransaction implements AddTransaction {
  @override
  Future<void> call(TransactionEntity transaction) async {}
}

class _FakeUpdateTransaction implements UpdateTransaction {
  @override
  Future<void> call(TransactionEntity transaction) async {}
}

class _FakeDeleteTransaction implements DeleteTransaction {
  bool called = false;

  @override
  Future<void> call(String id) async {
    called = true;
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    await sl.reset();
  });

  void registerCubit({
    List<TransactionEntity> transactions = const [],
    Object? error,
    _FakeDeleteTransaction? deleteTransaction,
  }) {
    sl.registerFactory<TransactionCubit>(
      () => TransactionCubit(
        getTransactions: _FakeGetTransactions(
          transactions: transactions,
          error: error,
        ),
        addTransaction: _FakeAddTransaction(),
        updateTransaction: _FakeUpdateTransaction(),
        deleteTransaction: deleteTransaction ?? _FakeDeleteTransaction(),
      ),
    );
  }

  testWidgets('menampilkan transaksi dikelompokkan per tanggal',
      (tester) async {
    registerCubit(
      transactions: [
        transaction(id: 't1', note: 'Makan siang'),
        transaction(id: 't2', note: 'Bensin', date: DateTime(2026, 3, 4)),
      ],
    );

    await tester.pumpWidget(const MaterialApp(home: HistoryPage()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.navHistory), findsOneWidget);
    expect(find.byType(TransactionCard), findsNWidgets(2));
    expect(find.text('Makan siang'), findsOneWidget);
    expect(find.text('Bensin'), findsOneWidget);
  });

  testWidgets('menampilkan empty state bila belum ada transaksi',
      (tester) async {
    registerCubit();

    await tester.pumpWidget(const MaterialApp(home: HistoryPage()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.emptyTransaction), findsOneWidget);
    expect(find.byType(TransactionCard), findsNothing);
  });

  testWidgets('menampilkan pesan error saat pemuatan gagal', (tester) async {
    registerCubit(error: Exception('gagal baca database'));

    await tester.pumpWidget(const MaterialApp(home: HistoryPage()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.errorTitle), findsOneWidget);
    expect(find.textContaining(ErrorStrings.loadTransaction), findsOneWidget);
    // Detail teknis tidak boleh bocor ke layar; cukup masuk log.
    expect(find.textContaining('gagal baca database'), findsNothing);
  });

  testWidgets('geser kartu lalu konfirmasi menghapus transaksi',
      (tester) async {
    final deleteTransaction = _FakeDeleteTransaction();
    registerCubit(
      transactions: [transaction(id: 't1', note: 'Makan siang')],
      deleteTransaction: deleteTransaction,
    );

    await tester.pumpWidget(const MaterialApp(home: HistoryPage()));
    await tester.pumpAndSettle();

    // Buka aksi hapus pada kartu (Slidable).
    await tester.drag(find.byType(TransactionCard), const Offset(-300, 0));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.delete_rounded).last);
    await tester.pumpAndSettle();

    // Dialog konfirmasi muncul.
    expect(find.text(AppStrings.confirmDelete), findsOneWidget);

    await tester.tap(find.text(AppStrings.delete));
    await tester.pumpAndSettle();

    expect(deleteTransaction.called, isTrue);
  });
}
