import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/domain/entities/trend_entity.dart';
import 'package:fintrack/presentation/widgets/charts/trend_line_chart.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final points = [
    TrendPoint(date: DateTime(2026, 12, 1), income: 100000, expense: 40000),
    TrendPoint(date: DateTime(2026, 12, 2), income: 250000, expense: 75000),
  ];

  Widget wrap(Widget child, {ThemeData? theme}) => MaterialApp(
        theme: theme,
        home: Scaffold(body: SizedBox(height: 320, child: child)),
      );

  testWidgets('tanpa titik menampilkan pesan kosong', (tester) async {
    await tester.pumpWidget(
      wrap(
        const TrendLineChart(
          points: [],
          dateRange: DateRange.daily,
          maxValue: 0,
        ),
      ),
    );

    expect(find.text(AppStrings.chartNoData), findsOneWidget);
    expect(find.byType(LineChart), findsNothing);
  });

  testWidgets('menggambar dua garis dengan maxValue terisi', (tester) async {
    await tester.pumpWidget(
      wrap(
        TrendLineChart(
          points: points,
          dateRange: DateRange.daily,
          maxValue: 250000,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    final chart = tester.widget<LineChart>(find.byType(LineChart));
    expect(chart.data.lineBarsData, hasLength(2));
    expect(chart.data.maxY, 250000);
    expect(chart.data.gridData.horizontalInterval, 62500);
    expect(chart.data.lineTouchData.enabled, isTrue);
  });

  testWidgets('maxValue 0 memakai rentang aman', (tester) async {
    await tester.pumpWidget(
      wrap(
        TrendLineChart(
          points: points,
          dateRange: DateRange.monthly,
          maxValue: 0,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    final chart = tester.widget<LineChart>(find.byType(LineChart));
    expect(chart.data.maxY, 1000);
    expect(chart.data.gridData.horizontalInterval, 250.0);
  });

  testWidgets('tema gelap dan tiap rentang tanggal tetap bisa digambar',
      (tester) async {
    for (final range in DateRange.values) {
      await tester.pumpWidget(
        wrap(
          TrendLineChart(points: points, dateRange: range, maxValue: 250000),
          theme: ThemeData.dark(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(LineChart), findsOneWidget);
    }
  });

  testWidgets('sentuhan pada chart tidak membuat widget error', (tester) async {
    await tester.pumpWidget(
      wrap(
        TrendLineChart(
          points: points,
          dateRange: DateRange.daily,
          maxValue: 250000,
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    final center = tester.getCenter(find.byType(LineChart));
    final gesture = await tester.startGesture(center);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(LineChart), findsOneWidget);
  });
}
