import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:fintrack/domain/entities/transaction_page.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:fintrack/domain/usecases/delete_transaction.dart';
import 'package:fintrack/domain/usecases/get_transaction.dart';
import 'package:fintrack/domain/usecases/update_transaction.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/pages/home/home_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

TransactionEntity transaction({
  required String id,
  required String note,
  int amount = 25000,
  String categoryName = 'Makanan',
}) {
  return TransactionEntity(
    id: id,
    amount: amount,
    type: TransactionType.expense,
    categoryId: 'cat-1',
    categoryName: categoryName,
    categoryIcon: 'restaurant',
    note: note,
    date: DateTime(2026, 3, 5),
    createdAt: DateTime(2026, 3, 5),
  );
}

/// Fake use case: mengembalikan data yang sudah disiapkan.
class _FakeGetTransactions implements GetTransactions {
  _FakeGetTransactions({this.transactions = const []});

  final List<TransactionEntity> transactions;

  @override
  Future<TransactionPage> call({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    int? limit,
    int? offset,
  }) async {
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
  @override
  Future<void> call(String id) async {}
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  void registerCubit({List<TransactionEntity> transactions = const []}) {
    sl.registerFactory<TransactionCubit>(
      () => TransactionCubit(
        getTransactions: _FakeGetTransactions(transactions: transactions),
        addTransaction: _FakeAddTransaction(),
        updateTransaction: _FakeUpdateTransaction(),
        deleteTransaction: _FakeDeleteTransaction(),
      ),
    );
  }

  setUp(() async {
    await sl.reset();
  });

  testWidgets('menampilkan transaksi terbaru di tab Beranda', (tester) async {
    registerCubit(
      transactions: [
        transaction(id: 't1', note: 'Makan siang'),
        transaction(id: 't2', note: 'Bensin', amount: 50000),
      ],
    );

    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.appName), findsOneWidget);
    expect(find.text(AppStrings.recentTransactions), findsOneWidget);
    expect(find.text('Makan siang'), findsOneWidget);
    expect(find.text('Bensin'), findsOneWidget);
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('menampilkan placeholder saat belum ada transaksi',
      (tester) async {
    registerCubit();

    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.emptyTransaction), findsOneWidget);
    expect(find.text(AppStrings.tapPlusToAdd), findsOneWidget);
  });

  testWidgets('tab lain baru dibangun saat dipilih', (tester) async {
    registerCubit(
      transactions: [transaction(id: 't1', note: 'Makan siang')],
    );

    await tester.pumpWidget(const MaterialApp(home: HomePage()));
    await tester.pumpAndSettle();

    // Tab Beranda aktif — FAB terlihat.
    expect(find.byType(FloatingActionButton), findsOneWidget);

    // Pindah ke tab Riwayat.
    await tester.tap(find.text(AppStrings.navHistory));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.navHistory), findsWidgets);
    expect(find.byType(FloatingActionButton), findsNothing);
  });
}
