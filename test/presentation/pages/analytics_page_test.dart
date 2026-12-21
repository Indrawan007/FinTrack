import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/domain/entities/trend_entity.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:fintrack/domain/usecases/get_trend.dart';
import 'package:fintrack/presentation/cubits/summary/summary_cubit.dart';
import 'package:fintrack/presentation/cubits/trend/trend_cubit.dart';
import 'package:fintrack/presentation/pages/analytics/analytics_page.dart';
import 'package:fintrack/presentation/widgets/charts/expense_pie_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

/// Fake use case trend: mencatat rentang yang diminta.
class _FakeGetTrend implements GetTrend {
  _FakeGetTrend({this.points = const []});

  final List<TrendPoint> points;
  final List<DateRange> requestedRanges = [];

  @override
  Future<List<TrendPoint>> call(DateRange dateRange) async {
    requestedRanges.add(dateRange);
    return points;
  }
}

class _FakeGetSummary implements GetSummary {
  @override
  Future<FinancialSummary> call({
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    return const FinancialSummary(
      totalIncome: 1500000,
      totalExpense: 600000,
      balance: 900000,
      expenseByCategory: {'Makanan': 500000, 'Transportasi': 100000},
    );
  }
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID', null);
  });

  late _FakeGetTrend getTrend;

  setUp(() async {
    await sl.reset();
    getTrend = _FakeGetTrend(
      points: [
        TrendPoint(
          date: DateTime(2026, 12, 1),
          income: 1500000,
          expense: 400000,
        ),
        TrendPoint(
          date: DateTime(2026, 12, 8),
          income: 0,
          expense: 200000,
        ),
      ],
    );

    sl.registerFactory<TrendCubit>(() => TrendCubit(getTrend: getTrend));
    sl.registerFactory<SummaryCubit>(
      () => SummaryCubit(getSummary: _FakeGetSummary()),
    );
  });

  Future<void> pumpPage(WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: AnalyticsPage()));
    await tester.pumpAndSettle();
  }

  testWidgets('menampilkan tiga tab dan filter rentang', (tester) async {
    await pumpPage(tester);

    expect(find.text(AppStrings.titleAnalytics), findsOneWidget);
    expect(find.text(AppStrings.analyticsTabTrend), findsOneWidget);
    expect(find.text(AppStrings.analyticsTabComparison), findsOneWidget);
    expect(find.text(AppStrings.analyticsTabDistribution), findsOneWidget);

    // Filter rentang: tiga pilihan.
    expect(find.byType(ChoiceChip), findsNWidgets(3));

    // Tab pertama berisi grafik trend; rentang awal = monthly.
    expect(find.text(AppStrings.trendTitle), findsOneWidget);
    expect(getTrend.requestedRanges, [DateRange.monthly]);
  });

  testWidgets('mengganti filter memuat ulang trend dengan rentang baru',
      (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text(DateRange.yearly.label));
    await tester.pumpAndSettle();

    expect(getTrend.requestedRanges.last, DateRange.yearly);

    await tester.tap(find.text(DateRange.weekly.label));
    await tester.pumpAndSettle();

    expect(getTrend.requestedRanges.last, DateRange.weekly);
  });

  testWidgets('tab Perbandingan menampilkan grafik perbandingan',
      (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text(AppStrings.analyticsTabComparison));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.comparisonTitle), findsOneWidget);
  });

  testWidgets('tab Distribusi memakai chart pie bersama', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.text(AppStrings.analyticsTabDistribution));
    await tester.pumpAndSettle();

    expect(find.text(AppStrings.distributionTitle), findsOneWidget);
    expect(find.byType(ExpensePieChart), findsOneWidget);
    // Legend ditampilkan di tab ini.
    expect(find.textContaining('Makanan'), findsWidgets);
  });
}
