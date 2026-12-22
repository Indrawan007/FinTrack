import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/core/utils/extensions.dart';
import 'package:fintrack/domain/entities/budget_entity.dart';
import 'package:fintrack/presentation/cubits/budget/budget_state.dart';
import 'package:fintrack/presentation/pages/budget/widgets/budget_card.dart';
import 'package:fintrack/presentation/pages/budget/widgets/budget_list_view.dart';
import 'package:fintrack/presentation/pages/budget/widgets/quick_range_presets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

/// Anggaran contoh dengan rentang yang masih berjalan.
BudgetEntity budget({
  String id = 'b1',
  String? categoryName = 'Makanan',
  int limitAmount = 1000000,
  int spentAmount = 250000,
  int daysAhead = 20,
}) {
  final now = DateTime.now();
  return BudgetEntity(
    id: id,
    categoryId: 'cat-$id',
    categoryName: categoryName,
    limitAmount: limitAmount,
    spentAmount: spentAmount,
    startDate: now.subtract(const Duration(days: 10)),
    endDate: now.add(Duration(days: daysAhead)),
    createdAt: now,
  );
}

Future<void> pumpWidget(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('BudgetCard', () {
    testWidgets('menampilkan kategori, nominal, dan sisa hari', (tester) async {
      final item = budget();
      await pumpWidget(
        tester,
        BudgetCard(budget: item, onEdit: () {}, onDelete: () {}),
      );

      expect(find.text('Makanan'), findsOneWidget);
      expect(
        find.text(
          AppStrings.budgetSpentOf(
            CurrencyFormatter.format(250000),
            CurrencyFormatter.format(1000000),
          ),
        ),
        findsOneWidget,
      );
      expect(
        find.text(
          '${DateFormatter.formatShort(item.startDate)} - '
          '${DateFormatter.formatShort(item.endDate)}',
        ),
        findsOneWidget,
      );
      expect(
        find.text(AppStrings.budgetDaysLeft(item.daysRemaining)),
        findsOneWidget,
      );
      expect(find.text(AppStrings.budgetUsedPercent('25.0')), findsOneWidget);
      expect(
        find.text(AppStrings.budgetRemaining(CurrencyFormatter.format(750000))),
        findsOneWidget,
      );
      // Belum melewati/mendekati batas: tidak ada badge.
      expect(find.text(AppStrings.budgetOverLabel), findsNothing);
      expect(find.text(AppStrings.budgetNearLabel), findsNothing);
    });

    testWidgets('memakai label Kategori bila nama kategori kosong',
        (tester) async {
      await pumpWidget(
        tester,
        BudgetCard(
          budget: budget(categoryName: null),
          onEdit: () {},
          onDelete: () {},
        ),
      );

      expect(find.text(AppStrings.category), findsOneWidget);
    });

    testWidgets('menandai anggaran yang mendekati batas', (tester) async {
      await pumpWidget(
        tester,
        BudgetCard(
          budget: budget(spentAmount: 900000),
          onEdit: () {},
          onDelete: () {},
        ),
      );

      expect(find.text(AppStrings.budgetNearLabel), findsOneWidget);
      expect(find.text(AppStrings.budgetOverLabel), findsNothing);
      expect(find.text(AppStrings.budgetUsedPercent('90.0')), findsOneWidget);
    });

    testWidgets('menandai anggaran yang melewati batas', (tester) async {
      await pumpWidget(
        tester,
        BudgetCard(
          budget: budget(spentAmount: 1250000),
          onEdit: () {},
          onDelete: () {},
        ),
      );

      expect(find.text(AppStrings.budgetOverLabel), findsOneWidget);
      expect(find.text(AppStrings.budgetNearLabel), findsNothing);
      expect(
        find.text(
          AppStrings.budgetOverAmount(CurrencyFormatter.format(250000)),
        ),
        findsOneWidget,
      );
    });

    testWidgets('menampilkan Berakhir saat masa berlaku habis', (tester) async {
      await pumpWidget(
        tester,
        BudgetCard(
          budget: budget(daysAhead: -1),
          onEdit: () {},
          onDelete: () {},
        ),
      );

      expect(find.text(AppStrings.budgetEnded), findsOneWidget);
    });

    testWidgets('menu titik-tiga meneruskan aksi edit dan hapus',
        (tester) async {
      var edited = 0;
      var deleted = 0;
      await pumpWidget(
        tester,
        BudgetCard(
          budget: budget(),
          onEdit: () => edited++,
          onDelete: () => deleted++,
        ),
      );

      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.editAction));
      await tester.pumpAndSettle();
      expect(edited, 1);

      await tester.tap(find.byIcon(Icons.more_vert_rounded));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.delete));
      await tester.pumpAndSettle();
      expect(deleted, 1);
    });
  });

  group('BudgetListView', () {
    testWidgets('menampilkan banner untuk anggaran lewat & hampir batas',
        (tester) async {
      final budgets = [
        budget(id: 'b1', spentAmount: 1200000),
        budget(id: 'b2', spentAmount: 900000),
        budget(id: 'b3', spentAmount: 100000),
      ];

      await pumpWidget(
        tester,
        BudgetListView(
          state: BudgetLoaded(budgets: budgets),
          onEdit: (_) {},
          onDelete: (_) {},
        ),
      );

      expect(
        find.text(AppStrings.budgetOverCount(1)),
        findsOneWidget,
      );
      expect(
        find.text(AppStrings.budgetNearLimitCount(1)),
        findsOneWidget,
      );
      expect(find.byType(BudgetCard), findsNWidgets(3));
    });

    testWidgets('tanpa anggaran bermasalah tidak ada banner', (tester) async {
      await pumpWidget(
        tester,
        BudgetListView(
          state: BudgetLoaded(budgets: [budget()]),
          onEdit: (_) {},
          onDelete: (_) {},
        ),
      );

      expect(find.text(AppStrings.budgetOverCount(1)), findsNothing);
      expect(find.text(AppStrings.budgetNearLimitCount(1)), findsNothing);
      expect(find.byType(BudgetCard), findsOneWidget);
    });

    testWidgets('meneruskan anggaran yang dipilih ke callback', (tester) async {
      final first = budget(id: 'b1');
      final second = budget(id: 'b2', categoryName: 'Transportasi');
      BudgetEntity? edited;
      BudgetEntity? deleted;

      await pumpWidget(
        tester,
        BudgetListView(
          state: BudgetLoaded(budgets: [first, second]),
          onEdit: (item) => edited = item,
          onDelete: (item) => deleted = item,
        ),
      );

      await tester.tap(find.byIcon(Icons.more_vert_rounded).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.editAction));
      await tester.pumpAndSettle();
      expect(edited, second);

      await tester.tap(find.byIcon(Icons.more_vert_rounded).at(1));
      await tester.pumpAndSettle();
      await tester.tap(find.text(AppStrings.delete));
      await tester.pumpAndSettle();
      expect(deleted, second);
    });
  });

  group('QuickRangePresets', () {
    testWidgets('preset 3 bulan memakai akhir bulan yang di-clamp',
        (tester) async {
      DateTime? start;
      DateTime? end;
      await pumpWidget(
        tester,
        QuickRangePresets(
          onSelect: (s, e) {
            start = s;
            end = e;
          },
        ),
      );

      await tester.tap(find.text(AppStrings.threeMonths));
      await tester.pumpAndSettle();

      final now = DateTime.now();
      // Yang diuji: tanggal 31 tidak "meleset" ke bulan berikutnya.
      final expected = now.addMonthsClamped(3);
      expect(start, isNotNull);
      expect(end!.year, expected.year);
      expect(end!.month, expected.month);
      expect(end!.day, expected.day);
    });

    testWidgets('preset bulan ini mencakup hari terakhir bulan berjalan',
        (tester) async {
      DateTime? end;
      await pumpWidget(
        tester,
        QuickRangePresets(onSelect: (_, e) => end = e),
      );

      await tester.tap(find.text(AppStrings.thisMonth));
      await tester.pumpAndSettle();

      final now = DateTime.now();
      expect(end!.day, DateTime(now.year, now.month + 1, 0).day);
    });
  });

  group('EmptyBudgetState', () {
    testWidgets('menampilkan ajakan membuat anggaran', (tester) async {
      var tapped = 0;
      await pumpWidget(
        tester,
        EmptyBudgetState(onAddTap: () => tapped++),
      );

      expect(find.text(AppStrings.noBudgetYet), findsOneWidget);
      expect(find.text(AppStrings.noBudgetYetSub), findsOneWidget);

      await tester.tap(find.text(AppStrings.createBudget));
      await tester.pumpAndSettle();
      expect(tapped, 1);
    });
  });
}
