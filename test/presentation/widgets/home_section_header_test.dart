import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:fintrack/presentation/pages/home/widgets/home_section_header.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

TransactionEntity transaction(String id) {
  return TransactionEntity(
    id: id,
    amount: 25000,
    type: TransactionType.expense,
    categoryId: 'cat-1',
    categoryName: 'Makanan',
    note: '',
    date: DateTime(2026, 12, 1),
    createdAt: DateTime(2026, 12, 1),
  );
}

void main() {
  Widget wrap(Widget child) => MaterialApp(home: Scaffold(body: child));

  testWidgets('state belum loaded hanya menampilkan judul', (tester) async {
    await tester.pumpWidget(
      wrap(
        HomeSectionHeader(
          state: const TransactionInitial(),
          maxTransactions: 5,
          onSeeAllTap: () {},
        ),
      ),
    );

    expect(find.text(AppStrings.recentTransactions), findsOneWidget);
    expect(find.text(AppStrings.seeAll), findsNothing);
    expect(find.textContaining('bulan ini'), findsNothing);
  });

  testWidgets('sedikit transaksi: info jumlah tanpa tombol lihat semua',
      (tester) async {
    await tester.pumpWidget(
      wrap(
        HomeSectionHeader(
          state: TransactionLoaded(
            transactions: [transaction('tx-1'), transaction('tx-2')],
          ),
          maxTransactions: 5,
          onSeeAllTap: () {},
        ),
      ),
    );

    expect(find.text(AppStrings.transactionsThisMonth(2)), findsOneWidget);
    expect(find.text(AppStrings.seeAll), findsNothing);
  });

  testWidgets('data kosong tidak menampilkan info jumlah', (tester) async {
    await tester.pumpWidget(
      wrap(
        HomeSectionHeader(
          state: const TransactionLoaded(transactions: []),
          maxTransactions: 5,
          onSeeAllTap: () {},
        ),
      ),
    );

    expect(find.text(AppStrings.transactionsThisMonth(0)), findsNothing);
    expect(find.text(AppStrings.seeAll), findsNothing);
  });

  testWidgets('hasMore menampilkan teks potongan + tombol lihat semua',
      (tester) async {
    var tapped = 0;

    await tester.pumpWidget(
      wrap(
        HomeSectionHeader(
          state: TransactionLoaded(
            transactions: [transaction('tx-1'), transaction('tx-2')],
            hasMore: true,
          ),
          maxTransactions: 2,
          onSeeAllTap: () => tapped++,
        ),
      ),
    );

    expect(find.text(AppStrings.showingRecentTransactions(2)), findsOneWidget);
    expect(find.text(AppStrings.seeAll), findsOneWidget);

    await tester.tap(find.text(AppStrings.seeAll));
    await tester.pump();

    expect(tapped, 1);
  });

  testWidgets('jumlah melebihi batas juga memunculkan tombol', (tester) async {
    await tester.pumpWidget(
      wrap(
        HomeSectionHeader(
          state: TransactionLoaded(
            transactions: [
              transaction('tx-1'),
              transaction('tx-2'),
              transaction('tx-3'),
            ],
          ),
          maxTransactions: 2,
          onSeeAllTap: () {},
        ),
      ),
    );

    expect(find.text(AppStrings.showingRecentTransactions(2)), findsOneWidget);
    expect(find.text(AppStrings.seeAll), findsOneWidget);
  });
}
