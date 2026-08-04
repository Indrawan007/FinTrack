import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/presentation/widgets/transaction_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_slidable/flutter_slidable.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/domain/entites/transaction_entity.dart';

void main() {
  // Dummy data
  final incomeTransaction = TransactionEntity(
    id: 'tx-001',
    amount: 5000000,
    type: TransactionType.income,
    categoryId: 'cat-001',
    categoryName: 'Gaji',
    categoryIcon: 'work',
    note: 'Gaji bulan Januari',
    date: DateTime(2024, 1, 15),
    createdAt: DateTime(2024, 1, 15),
  );

  final expenseTransaction = TransactionEntity(
    id: 'tx-002',
    amount: 50000,
    type: TransactionType.expense,
    categoryId: 'cat-002',
    categoryName: 'Makanan',
    categoryIcon: 'restaurant',
    note: 'Makan siang',
    date: DateTime(2024, 1, 15),
    createdAt: DateTime(2024, 1, 15),
  );

  Widget buildTestApp(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: child),
    );
  }

  group('TransactionCard Widget', () {
    testWidgets(
      'should display income transaction with + prefix',
      (WidgetTester tester) async {
        // Arrange
        await tester.pumpWidget(
          buildTestApp(
            TransactionCard(transaction: incomeTransaction),
          ),
        );

        // Assert
        expect(find.text('Gaji'), findsOneWidget);
        expect(find.text('Gaji bulan Januari'), findsOneWidget);
        expect(find.textContaining('+ Rp'), findsOneWidget);
        expect(find.textContaining('5.000.000'), findsOneWidget);
      },
    );

    testWidgets(
      'should display expense transaction with - prefix',
      (WidgetTester tester) async {
        // Arrange
        await tester.pumpWidget(
          buildTestApp(
            TransactionCard(transaction: expenseTransaction),
          ),
        );

        // Assert
        expect(find.text('Makanan'), findsOneWidget);
        expect(find.text('Makan siang'), findsOneWidget);
        expect(find.textContaining('- Rp'), findsOneWidget);
      },
    );

    testWidgets(
      'should not show note when note is empty',
      (WidgetTester tester) async {
        // Arrange
        final noNoteTransaction = incomeTransaction.copyWith(note: '');

        await tester.pumpWidget(
          buildTestApp(
            TransactionCard(transaction: noNoteTransaction),
          ),
        );

        // Assert - note kosong tidak ditampilkan
        expect(find.text(''), findsNothing);
        expect(find.text('Gaji'), findsOneWidget);
      },
    );

    testWidgets(
      'should call onDelete when delete action triggered',
      (WidgetTester tester) async {
        // Arrange
        bool deleteCallled = false;

        await tester.pumpWidget(
          buildTestApp(
            TransactionCard(
              transaction: expenseTransaction,
              onDelete: () => deleteCallled = true,
            ),
          ),
        );

        // Act - swipe kiri untuk reveal delete action
        await tester.drag(
          find.byType(Slidable),
          const Offset(-300, 0),
        );
        await tester.pumpAndSettle();

        // Tap tombol hapus
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();

        // Assert
        expect(deleteCallled, true);
      },
    );

    testWidgets(
      'should render Slidable widget',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildTestApp(
            TransactionCard(transaction: incomeTransaction),
          ),
        );

        expect(find.byType(Slidable), findsOneWidget);
      },
    );
  });
}
