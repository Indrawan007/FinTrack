import 'dart:async';

import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/domain/entities/category_entity.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:fintrack/domain/entities/transaction_page.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:fintrack/domain/usecases/delete_transaction.dart';
import 'package:fintrack/domain/usecases/get_transaction.dart';
import 'package:fintrack/domain/usecases/manage_category.dart';
import 'package:fintrack/domain/usecases/update_transaction.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/pages/home/add_transaction/add_transaction_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

CategoryEntity category({
  required String id,
  required String name,
  TransactionType type = TransactionType.expense,
}) {
  return CategoryEntity(
    id: id,
    name: name,
    icon: 'restaurant',
    type: type,
    createdAt: DateTime(2026, 1, 1),
  );
}

class _FakeManageCategory implements ManageCategory {
  _FakeManageCategory(this.categories);

  final List<CategoryEntity> categories;

  @override
  Future<List<CategoryEntity>> getAll({TransactionType? type}) async {
    if (type == null) return categories;
    return categories.where((item) => item.type == type).toList();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeGetTransactions implements GetTransactions {
  @override
  Future<TransactionPage> call({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    int? limit,
    int? offset,
  }) async {
    return const TransactionPage(transactions: []);
  }
}

class _FakeAddTransaction implements AddTransaction {
  TransactionEntity? saved;
  int calls = 0;

  /// Bila diisi, penyimpanan ditahan sampai completer diselesaikan — dipakai
  /// untuk menguji ketukan ganda saat penyimpanan masih berjalan.
  Completer<void>? gate;

  @override
  Future<void> call(TransactionEntity transaction) async {
    calls++;
    saved = transaction;
    final pending = gate;
    if (pending != null) await pending.future;
  }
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
  late _FakeAddTransaction addTransaction;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    await sl.reset();
    addTransaction = _FakeAddTransaction();

    sl.registerFactory<CategoryCubit>(
      () => CategoryCubit(
        manageCategory: _FakeManageCategory([
          category(id: 'cat-1', name: 'Makanan'),
          category(id: 'cat-2', name: 'Transportasi'),
          category(
            id: 'cat-3',
            name: 'Gaji',
            type: TransactionType.income,
          ),
        ]),
      ),
    );
    sl.registerFactory<TransactionCubit>(
      () => TransactionCubit(
        getTransactions: _FakeGetTransactions(),
        addTransaction: addTransaction,
        updateTransaction: _FakeUpdateTransaction(),
        deleteTransaction: _FakeDeleteTransaction(),
      ),
    );
  });

  /// Buka halaman lewat `openTransactionEditor` supaya `Navigator.pop` valid.
  Future<void> openEditor(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => openTransactionEditor(context),
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan form dan kategori sesuai tipe', (tester) async {
    await openEditor(tester);

    expect(find.text(AppStrings.addTransaction), findsOneWidget);
    // Label muncul di toggle dan di badge kategori.
    expect(find.text(TransactionType.expense.label), findsWidgets);
    expect(find.text(TransactionType.income.label), findsWidgets);
    expect(find.text('Makanan'), findsOneWidget);
    expect(find.text('Transportasi'), findsOneWidget);

    // Kategori pemasukan belum tampil sebelum tipe diganti.
    expect(find.text('Gaji'), findsNothing);
  });

  testWidgets('ganti tipe memuat ulang kategori', (tester) async {
    await openEditor(tester);

    await tester.tap(find.text(TransactionType.income.label));
    await tester.pumpAndSettle();

    expect(find.text('Gaji'), findsOneWidget);
    expect(find.text('Makanan'), findsNothing);
  });

  testWidgets('nominal kosong memunculkan pesan validasi', (tester) async {
    await openEditor(tester);

    await tester.ensureVisible(find.text(AppStrings.save));
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.requiredField), findsOneWidget);
    expect(addTransaction.saved, isNull);
  });

  testWidgets('simpan transaksi mengirim data ke usecase', (tester) async {
    await openEditor(tester);

    await tester.enterText(find.byType(TextFormField).first, '250000');
    await tester.ensureVisible(find.text('Makanan'));
    await tester.tap(find.text('Makanan'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(AppStrings.save));
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(addTransaction.saved, isNotNull);
    expect(addTransaction.saved!.amount, 250000);
    expect(addTransaction.saved!.categoryId, 'cat-1');
    expect(addTransaction.saved!.type, TransactionType.expense);

    // Halaman tertutup setelah tersimpan.
    expect(find.text(AppStrings.addTransaction), findsNothing);
  });

  testWidgets('dua ketukan cepat hanya menyimpan satu transaksi',
      (tester) async {
    await openEditor(tester);

    await tester.enterText(find.byType(TextFormField).first, '50000');
    await tester.ensureVisible(find.text('Makanan'));
    await tester.tap(find.text('Makanan'));
    await tester.pumpAndSettle();

    // Tahan penyimpanan pertama: ketukan kedua harus diabaikan, bukan
    // membuat transaksi duplikat.
    addTransaction.gate = Completer<void>();

    await tester.ensureVisible(find.text(AppStrings.save));
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();
    await tester.tap(find.text(AppStrings.save));
    await tester.pump();

    expect(addTransaction.calls, 1, reason: 'ketukan kedua harus diabaikan');

    addTransaction.gate!.complete();
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.addTransaction), findsNothing);
  });
}
