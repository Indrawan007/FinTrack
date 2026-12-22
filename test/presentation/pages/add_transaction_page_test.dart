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

  /// Bila true, penyimpanan melempar — untuk menguji jalur gagal simpan.
  bool fail = false;

  /// Bila diisi, penyimpanan ditahan sampai completer diselesaikan — dipakai
  /// untuk menguji ketukan ganda saat penyimpanan masih berjalan.
  Completer<void>? gate;

  @override
  Future<void> call(TransactionEntity transaction) async {
    calls++;
    saved = transaction;
    final pending = gate;
    if (pending != null) await pending.future;
    if (fail) throw Exception('database penuh');
  }
}

class _FakeUpdateTransaction implements UpdateTransaction {
  TransactionEntity? saved;
  int calls = 0;

  @override
  Future<void> call(TransactionEntity transaction) async {
    calls++;
    saved = transaction;
  }
}

class _FakeDeleteTransaction implements DeleteTransaction {
  @override
  Future<void> call(String id) async {}
}

void main() {
  late _FakeAddTransaction addTransaction;
  late _FakeUpdateTransaction updateTransaction;

  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  setUp(() async {
    await sl.reset();
    addTransaction = _FakeAddTransaction();
    updateTransaction = _FakeUpdateTransaction();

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
        updateTransaction: updateTransaction,
        deleteTransaction: _FakeDeleteTransaction(),
      ),
    );
  });

  /// Buka halaman lewat `openTransactionEditor` supaya `Navigator.pop` valid.
  Future<void> openEditor(
    WidgetTester tester, {
    TransactionEntity? initial,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () => openTransactionEditor(
                  context,
                  initial: initial,
                ),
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

  testWidgets('tanpa memilih kategori memunculkan pesan pilih kategori',
      (tester) async {
    await openEditor(tester);

    await tester.enterText(find.byType(TextFormField).first, '15000');
    await tester.ensureVisible(find.text(AppStrings.save));
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.selectCategoryFirst), findsOneWidget);
    expect(addTransaction.calls, 0);
  });

  testWidgets('simpan gagal: pesan gagal tampil dan halaman tetap terbuka',
      (tester) async {
    addTransaction.fail = true;
    await openEditor(tester);

    await tester.enterText(find.byType(TextFormField).first, '25000');
    await tester.ensureVisible(find.text('Makanan'));
    await tester.tap(find.text('Makanan'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text(AppStrings.save));
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.transactionSaveFailed), findsOneWidget);
    expect(find.text(AppStrings.addTransaction), findsOneWidget);
  });

  testWidgets('mode edit mengisi data lama dan memanggil update',
      (tester) async {
    final lama = TransactionEntity(
      id: 'tx-lama',
      amount: 250000,
      type: TransactionType.expense,
      categoryId: 'cat-1',
      categoryName: 'Makanan',
      note: 'makan siang',
      date: DateTime(2026, 12, 5),
      createdAt: DateTime(2026, 12, 1),
    );

    await openEditor(tester, initial: lama);

    // Nominal & catatan lama sudah terisi.
    expect(find.text('250.000'), findsOneWidget);
    expect(find.text('makan siang'), findsOneWidget);

    await tester.ensureVisible(find.text(AppStrings.save));
    await tester.tap(find.text(AppStrings.save));
    await tester.pumpAndSettle();

    // Baris yang sama diperbarui, bukan digandakan.
    expect(addTransaction.calls, 0);
    expect(updateTransaction.calls, 1);
    expect(updateTransaction.saved!.id, 'tx-lama');
    expect(updateTransaction.saved!.createdAt, lama.createdAt);
    expect(updateTransaction.saved!.categoryId, 'cat-1');
    expect(updateTransaction.saved!.amount, 250000);
  });
}
