import 'package:fintrack/core/theme/app_theme.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget buildTestApp(Widget child) {
    return MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(body: child),
    );
  }

  group('EmptyState Widget', () {
    testWidgets(
      'should display title and subtitle',
      (WidgetTester tester) async {
        // Arrange
        const title = 'Belum ada transaksi';
        const subtitle = 'Mulai catat keuanganmu';

        await tester.pumpWidget(
          buildTestApp(
            const EmptyState(
              title: title,
              subtitle: subtitle,
            ),
          ),
        );

        // Assert
        expect(find.text(title), findsOneWidget);
        expect(find.text(subtitle), findsOneWidget);
      },
    );

    testWidgets(
      'should display custom icon',
      (WidgetTester tester) async {
        // Arrange
        const customIcon = Icons.savings_rounded;

        await tester.pumpWidget(
          buildTestApp(
            const EmptyState(
              icon: customIcon,
              title: 'Test',
              subtitle: 'Test subtitle',
            ),
          ),
        );

        // Assert
        expect(find.byIcon(customIcon), findsOneWidget);
      },
    );

    testWidgets(
      'should display default icon when not specified',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildTestApp(
            const EmptyState(
              title: 'Test',
              subtitle: 'Test subtitle',
            ),
          ),
        );

        // Default icon = Icons.receipt_long_rounded
        expect(
          find.byIcon(Icons.receipt_long_rounded),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'should be centered on screen',
      (WidgetTester tester) async {
        await tester.pumpWidget(
          buildTestApp(
            const EmptyState(
              title: 'Test',
              subtitle: 'Test subtitle',
            ),
          ),
        );

        expect(find.byType(Center), findsWidgets);
      },
    );
  });
}
