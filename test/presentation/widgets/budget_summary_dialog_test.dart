import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/budget_message_generator.dart';
import 'package:fintrack/domain/entities/budget_entity.dart';
import 'package:fintrack/presentation/widgets/budget_summary_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

/// Anggaran yang baru saja berakhir (endDate kemarin).
BudgetEntity expiredBudget({
  String id = 'b1',
  String? categoryName = 'Makanan',
  int limitAmount = 1000000,
  int spentAmount = 750000,
}) {
  final end = DateTime.now().subtract(const Duration(days: 1));
  return BudgetEntity(
    id: id,
    categoryId: 'cat-$id',
    categoryName: categoryName,
    limitAmount: limitAmount,
    spentAmount: spentAmount,
    startDate: end.subtract(const Duration(days: 29)),
    endDate: end,
    createdAt: end.subtract(const Duration(days: 29)),
  );
}

/// Buka dialog lewat helper `show`, seperti pemakaian sebenarnya.
Future<void> openDialog(
  WidgetTester tester, {
  required List<BudgetEntity> budgets,
  required VoidCallback onDismiss,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => BudgetSummaryDialog.show(
              context,
              expiredBudgets: budgets,
              onDismiss: onDismiss,
            ),
            child: const Text('buka'),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('buka'));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  testWidgets('menampilkan hasil akhir satu anggaran', (tester) async {
    final budget = expiredBudget();
    await openDialog(tester, budgets: [budget], onDismiss: () {});

    final summary = BudgetMessageGenerator.generate(budget);

    expect(find.byType(BudgetSummaryDialog), findsOneWidget);
    expect(find.text(AppStrings.budgetExpiredTitle), findsOneWidget);
    expect(find.text(AppStrings.budgetExpiredCount(1)), findsOneWidget);
    // Judul & emoji tetap; kalimat motivasinya acak sehingga dicek per bagian.
    expect(find.text(summary.title), findsOneWidget);
    expect(find.text(summary.emoji), findsOneWidget);
    expect(find.textContaining('dari anggaran "Makanan"'), findsOneWidget);
    expect(find.textContaining('Sisa: Rp 250.000'), findsOneWidget);
  });

  testWidgets('menampilkan beberapa anggaran sekaligus', (tester) async {
    final first = expiredBudget();
    final second = expiredBudget(
      id: 'b2',
      categoryName: 'Transportasi',
      spentAmount: 1500000,
    );

    await openDialog(
      tester,
      budgets: [first, second],
      onDismiss: () {},
    );

    expect(find.text(AppStrings.budgetExpiredCount(2)), findsOneWidget);
    expect(find.text(BudgetMessageGenerator.generate(first).title),
        findsOneWidget);
    expect(find.textContaining('"Makanan"'), findsOneWidget);
    expect(find.textContaining('"Transportasi"'), findsOneWidget);
  });

  testWidgets('tombol Mengerti menutup dialog dan memanggil onDismiss',
      (tester) async {
    var dismissed = 0;
    await openDialog(
      tester,
      budgets: [expiredBudget()],
      onDismiss: () => dismissed++,
    );

    await tester.tap(find.text(AppStrings.understoodThanks));
    await tester.pumpAndSettle();

    expect(dismissed, 1);
    expect(find.byType(BudgetSummaryDialog), findsNothing);
  });

  testWidgets('dialog tidak bisa ditutup dengan mengetuk luar area',
      (tester) async {
    await openDialog(tester, budgets: [expiredBudget()], onDismiss: () {});

    // Barrier menutupi layar; mengetuk di pojok atas tidak menutup dialog.
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();

    expect(find.byType(BudgetSummaryDialog), findsOneWidget);
  });
}
