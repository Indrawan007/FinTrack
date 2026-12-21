import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/presentation/cubits/summary/summary_cubit.dart';
import 'package:fintrack/presentation/cubits/trend/trend_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'widgets/comparison_tab.dart';
import 'widgets/date_range_filter.dart';
import 'widgets/distribution_tab.dart';
import 'widgets/trend_tab.dart';

/// Halaman Analytics lengkap dengan berbagai visualisasi.
///
/// Fitur:
/// - 📈 Line chart trend income vs expense
/// - 📊 Bar chart perbandingan per periode
/// - 🥧 Pie chart distribusi pengeluaran per kategori
/// - 🔘 Filter DateRange (Weekly / Monthly / Yearly)
class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage>
    with SingleTickerProviderStateMixin {
  late final TrendCubit _trendCubit;
  late final SummaryCubit _summaryCubit;
  late final TabController _tabController;

  DateRange _selectedRange = DateRange.monthly;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _trendCubit = sl<TrendCubit>();
    _summaryCubit = sl<SummaryCubit>();

    _trendCubit.loadTrend(_selectedRange);
    _summaryCubit.loadSummary();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _trendCubit.close();
    _summaryCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _trendCubit),
        BlocProvider.value(value: _summaryCubit),
      ],
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.titleAnalytics),
          bottom: TabBar(
            controller: _tabController,
            tabs: const [
              Tab(text: AppStrings.analyticsTabTrend),
              Tab(text: AppStrings.analyticsTabComparison),
              Tab(text: AppStrings.analyticsTabDistribution),
            ],
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.lightTextSecondary,
            indicatorColor: AppColors.primary,
          ),
        ),
        body: Column(
          children: [
            // ── Date Range Filter ──
            DateRangeFilter(
              selected: _selectedRange,
              onChanged: (range) {
                setState(() => _selectedRange = range);
                _trendCubit.loadTrend(range);
              },
            ),

            // ── Tab Views ──
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: const [
                  // Tab 1: Line Chart Trend
                  TrendTab(),
                  // Tab 2: Bar Chart Perbandingan
                  ComparisonTab(),
                  // Tab 3: Pie Chart Distribusi
                  DistributionTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
