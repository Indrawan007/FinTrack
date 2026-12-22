import 'dart:async';

import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/domain/entities/category_entity.dart';
import 'package:fintrack/domain/usecases/manage_category.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:fintrack/presentation/pages/budget/widgets/category_selector.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

CategoryEntity category(String id, String name) {
  return CategoryEntity(
    id: id,
    name: name,
    icon: 'restaurant',
    type: TransactionType.expense,
    createdAt: DateTime(2026, 1, 1),
  );
}

class _FakeManageCategory implements ManageCategory {
  _FakeManageCategory({this.categories = const []});

  final List<CategoryEntity> categories;
  Completer<void>? gate;

  @override
  Future<List<CategoryEntity>> getAll({TransactionType? type}) async {
    final pending = gate;
    if (pending != null) await pending.future;
    return categories;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late CategoryCubit cubit;

  Future<void> pumpGrid(
    WidgetTester tester, {
    CategoryEntity? selected,
    void Function(CategoryEntity)? onSelect,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider<CategoryCubit>.value(
            value: cubit,
            child: CategoryGrid(
              selectedCategory: selected,
              onSelect: onSelect ?? (_) {},
            ),
          ),
        ),
      ),
    );
  }

  tearDown(() async {
    await cubit.close();
  });

  testWidgets('menampilkan loading saat kategori dimuat', (tester) async {
    final usecase = _FakeManageCategory(
      categories: [category('cat-1', 'Makanan')],
    )..gate = Completer<void>();
    cubit = CategoryCubit(manageCategory: usecase);
    unawaited(cubit.loadCategories());

    await pumpGrid(tester);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    usecase.gate!.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('kategori pengeluaran kosong menampilkan petunjuk',
      (tester) async {
    cubit = CategoryCubit(manageCategory: _FakeManageCategory());
    await cubit.loadCategories();

    await pumpGrid(tester);

    expect(find.text(AppStrings.noExpenseCategory), findsOneWidget);
  });

  testWidgets('menampilkan grid dan meneruskan pilihan', (tester) async {
    cubit = CategoryCubit(
      manageCategory: _FakeManageCategory(
        categories: [
          category('cat-1', 'Makanan'),
          category('cat-2', 'Transportasi'),
          category('cat-3', 'Belanja'),
        ],
      ),
    );
    await cubit.loadCategories();

    CategoryEntity? selected;
    await pumpGrid(
      tester,
      selected: category('cat-2', 'Transportasi'),
      onSelect: (item) => selected = item,
    );

    expect(find.text('Makanan'), findsOneWidget);
    expect(find.text('Transportasi'), findsOneWidget);
    expect(find.text('Belanja'), findsOneWidget);

    await tester.tap(find.text('Makanan'));
    await tester.pump();

    expect(selected?.id, 'cat-1');
  });

  testWidgets('CategoryInfoCard menampilkan nama kategori', (tester) async {
    cubit = CategoryCubit(manageCategory: _FakeManageCategory());
    await cubit.loadCategories();

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CategoryInfoCard(categoryName: 'Makanan'),
        ),
      ),
    );

    expect(find.text(AppStrings.category), findsOneWidget);
    expect(find.text('Makanan'), findsOneWidget);
  });
}
