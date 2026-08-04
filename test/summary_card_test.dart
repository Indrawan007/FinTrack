import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/presentation/widgets/summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Helper untuk wrap widget dengan MaterialApp & tema
  Widget buildTestApp(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: child),
    );
  }

  group('SummaryCard Widget', () {
    testWidgets(
      'should render balance, income, expense correctly',
      (WidgetTester tester) async {
        // Arrange
        await tester.pumpWidget(
          buildTestApp(
            const SummaryCard(
              balance: 2000000,
              totalIncome: 5000000,
              totalExpense: 3000000,
            ),
          ),
        );

        // Assert - cek teks yang muncul di layar
        expect(find.text('Saldo Bulan Ini'), findsOneWidget);
        expect(find.text('Pemasukan'), findsOneWidget);
        expect(find.text('Pengeluaran'), findsOneWidget);

        // Format currency harus muncul
        expect(find.textContaining('2.000.000'), findsWidgets);
      },
    );

    testWidgets(
      'should show zero values when all amounts are 0',
      (WidgetTester tester) async {
        // Arrange
        await tester.pumpWidget(
          buildTestApp(
            const SummaryCard(
              balance: 0,
              totalIncome: 0,
              totalExpense: 0,
            ),
          ),
        );

        // Assert
        expect(find.text('Saldo Bulan Ini'), findsOneWidget);
        expect(find.textContaining('Rp'), findsWidgets);
      },
    );

    testWidgets(
      'should display gradient container',
      (WidgetTester tester) async {
        // Arrange
        await tester.pumpWidget(
          buildTestApp(
            const SummaryCard(
              balance: 1000000,
              totalIncome: 2000000,
              totalExpense: 1000000,
            ),
          ),
        );

        // Assert - Container dengan gradient harus ada
        final container = tester.widget<Container>(
          find.descendant(
            of: find.byType(SummaryCard),
            matching: find.byType(Container).first,
          ),
        );

        final decoration = container.decoration as BoxDecoration?;
        expect(decoration?.gradient, isNotNull);
      },
    );

    testWidgets(
      'should render income icon (arrow down)',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildTestApp(
            const SummaryCard(
              balance: 0,
              totalIncome: 0,
              totalExpense: 0,
            ),
          ),
        );

        expect(
          find.byIcon(Icons.arrow_downward_rounded),
          findsOneWidget,
        );
        expect(
          find.byIcon(Icons.arrow_upward_rounded),
          findsOneWidget,
        );
      },
    );
  });
}
