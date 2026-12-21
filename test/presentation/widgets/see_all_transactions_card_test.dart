import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/presentation/pages/home/widgets/see_all_transactions_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpCard(
  WidgetTester tester, {
  required int remainingCount,
  required VoidCallback onTap,
  ThemeData? theme,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: theme,
      home: Scaffold(
        body: SeeAllTransactionsCard(
          remainingCount: remainingCount,
          onTap: onTap,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('menampilkan jumlah transaksi lain dan petunjuk', (tester) async {
    await pumpCard(tester, remainingCount: 7, onTap: () {});

    expect(
      find.text(AppStrings.seeOtherTransactions(7)),
      findsOneWidget,
    );
    expect(find.text(AppStrings.seeAllHint), findsOneWidget);
    expect(find.byIcon(Icons.history_rounded), findsOneWidget);
    expect(find.byIcon(Icons.arrow_forward_ios_rounded), findsOneWidget);
  });

  testWidgets('mengetuk kartu memanggil onTap', (tester) async {
    var tapped = 0;
    await pumpCard(tester, remainingCount: 3, onTap: () => tapped++);

    await tester.tap(find.byType(SeeAllTransactionsCard));
    await tester.pumpAndSettle();

    expect(tapped, 1);
  });

  testWidgets('tetap tampil di tema gelap', (tester) async {
    await pumpCard(
      tester,
      remainingCount: 2,
      onTap: () {},
      theme: ThemeData.dark(),
    );

    expect(find.text(AppStrings.seeOtherTransactions(2)), findsOneWidget);
    expect(find.text(AppStrings.seeAllHint), findsOneWidget);
  });
}
