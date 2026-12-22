import 'dart:async';

import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/domain/entities/category_entity.dart';
import 'package:fintrack/domain/usecases/manage_category.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:fintrack/presentation/pages/home/add_transaction/widgets/transaction_category_selector.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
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

/// Fake usecase kategori: hasilnya diatur per test.
class _FakeManageCategory implements ManageCategory {
  _FakeManageCategory({this.categories = const [], this.error});

  final List<CategoryEntity> categories;
  final Object? error;

  /// Bila diisi, pemuatan ditahan sampai completer diselesaikan (state
  /// loading bisa diperiksa).
  Completer<void>? gate;

  @override
  Future<List<CategoryEntity>> getAll({TransactionType? type}) async {
    final pending = gate;
    if (pending != null) await pending.future;
    final failure = error;
    if (failure != null) throw failure;
    if (type == null) return categories;
    return categories.where((item) => item.type == type).toList();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final expenses = [
    category(id: 'cat-1', name: 'Makanan'),
    category(id: 'cat-2', name: 'Transportasi'),
  ];
  final incomes = [
    category(id: 'cat-3', name: 'Gaji', type: TransactionType.income),
  ];

  late CategoryCubit cubit;
  late _FakeManageCategory usecase;

  Future<void> pumpSelector(
    WidgetTester tester, {
    required TransactionType type,
    String? selectedId,
    ValueChanged<CategoryEntity>? onSelected,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<CategoryCubit>.value(
            value: cubit,
            child: TransactionCategorySelector(
              selectedType: type,
              selectedCategoryId: selectedId,
              onSelected: onSelected ?? (_) {},
            ),
          ),
        ),
      ),
    );
  }

  tearDown(() async {
    await cubit.close();
  });

  testWidgets('menampilkan indikator loading saat kategori dimuat',
      (tester) async {
    usecase = _FakeManageCategory(categories: [...expenses, ...incomes])
      ..gate = Completer<void>();
    cubit = CategoryCubit(manageCategory: usecase);
    unawaited(cubit.loadCategories());

    await pumpSelector(tester, type: TransactionType.expense);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    usecase.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('hanya menampilkan kategori sesuai tipe aktif', (tester) async {
    usecase = _FakeManageCategory(categories: [...expenses, ...incomes]);
    cubit = CategoryCubit(manageCategory: usecase);
    await cubit.loadCategories();

    await pumpSelector(tester, type: TransactionType.expense);

    expect(find.text('Makanan'), findsOneWidget);
    expect(find.text('Transportasi'), findsOneWidget);
    expect(find.text('Gaji'), findsNothing);
  });

  testWidgets('tipe tanpa kategori menampilkan ajakan membuat kategori',
      (tester) async {
    usecase = _FakeManageCategory(categories: expenses);
    cubit = CategoryCubit(manageCategory: usecase);
    await cubit.loadCategories();

    await pumpSelector(tester, type: TransactionType.income);

    expect(
      find.text(AppStrings.noCategoryForType(TransactionType.income.label)),
      findsOneWidget,
    );
  });

  testWidgets('gagal memuat menampilkan pesan error yang ramah',
      (tester) async {
    usecase = _FakeManageCategory(error: Exception('db rusak'));
    cubit = CategoryCubit(manageCategory: usecase);
    await cubit.loadCategories();

    await pumpSelector(tester, type: TransactionType.expense);

    expect(
      find.text(AppStrings.categoryLoadFailed(ErrorStrings.loadCategory)),
      findsOneWidget,
    );
    // Detail teknis tidak boleh tampil di layar.
    expect(find.textContaining('db rusak'), findsNothing);
  });

  testWidgets('menekan chip meneruskan kategori yang dipilih', (tester) async {
    usecase = _FakeManageCategory(categories: [...expenses, ...incomes]);
    cubit = CategoryCubit(manageCategory: usecase);
    await cubit.loadCategories();

    CategoryEntity? selected;
    await pumpSelector(
      tester,
      type: TransactionType.expense,
      onSelected: (item) => selected = item,
    );

    await tester.tap(find.text('Transportasi'));
    await tester.pump();

    expect(selected?.id, 'cat-2');
  });
}
