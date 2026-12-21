import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/presentation/cubits/summary/summary_cubit.dart';
import 'package:fintrack/presentation/cubits/summary/summary_state.dart';
import 'package:fintrack/presentation/cubits/trend/trend_cubit.dart';
import 'package:fintrack/presentation/cubits/trend/trend_state.dart';
import 'package:fintrack/presentation/widgets/charts/balance_bar_chart.dart';
import 'package:fintrack/presentation/widgets/charts/expense_pie_chart.dart';
import 'package:fintrack/presentation/widgets/charts/trend_line_chart.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
            _DateRangeFilter(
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
                children: [
                  // Tab 1: Line Chart Trend
                  _TrendTab(),
                  // Tab 2: Bar Chart Perbandingan
                  _ComparisonTab(),
                  // Tab 3: Pie Chart Distribusi
                  _DistributionTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// DATE RANGE FILTER
// ============================================================

class _DateRangeFilter extends StatelessWidget {
  final DateRange selected;
  final void Function(DateRange) onChanged;

  const _DateRangeFilter({
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          DateRange.weekly,
          DateRange.monthly,
          DateRange.yearly,
        ].map((range) {
          final isSelected = range == selected;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: Text(range.label),
              selected: isSelected,
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : null,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                fontSize: 13,
              ),
              onSelected: (_) => onChanged(range),
            ),
          );
        }).toList(),
      ),
    );
  }
}

// ============================================================
// TAB 1: TREND (LINE CHART)
// ============================================================

class _TrendTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrendCubit, TrendState>(
      builder: (context, state) {
        return switch (state) {
          TrendLoading() => const Center(child: CircularProgressIndicator()),
          TrendError(:final message) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: AppStrings.loadDataFailed,
              subtitle: message,
            ),
          TrendLoaded(:final points, :final selectedRange, :final maxValue) =>
            points.isEmpty
                ? const EmptyState(
                    icon: Icons.show_chart_rounded,
                    title: AppStrings.noData,
                    subtitle: AppStrings.emptyTrendSub,
                  )
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Chart ──
                        Text(
                          AppStrings.trendTitle,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          AppStrings.trendSubtitle,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 16),

                        // Line Chart (dibungkus Semantics agar terbaca
                        // pembaca layar)
                        Semantics(
                          label: AppStrings.a11yTrendChart,
                          child: SizedBox(
                            height: 220,
                            child: TrendLineChart(
                              points: points,
                              dateRange: selectedRange,
                              maxValue: maxValue,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // ── Legend ──
                        _ChartLegend(),
                        const SizedBox(height: 24),

                        // ── Summary Cards ──
                        _TrendSummaryCards(points: points),
                      ],
                    ),
                  ),
          _ => const SizedBox.shrink(),
        };
      },
    );
  }
}

// ============================================================
// TAB 2: COMPARISON (BAR CHART)
// ============================================================

class _ComparisonTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TrendCubit, TrendState>(
      builder: (context, state) {
        return switch (state) {
          TrendLoading() => const Center(child: CircularProgressIndicator()),
          TrendLoaded(:final points, :final maxValue) => points.isEmpty
              ? const EmptyState(
                  icon: Icons.bar_chart_rounded,
                  title: AppStrings.noData,
                  subtitle: AppStrings.emptyComparisonSub,
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.comparisonTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        AppStrings.comparisonSubtitle,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),

                      Semantics(
                        label: AppStrings.a11yBalanceChart,
                        child: SizedBox(
                          height: 240,
                          child: BalanceBarChart(
                            points: points,
                            maxValue: maxValue,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      _ChartLegend(),
                      const SizedBox(height: 24),

                      // Tabel ringkasan per periode
                      _PeriodSummaryTable(points: points),
                    ],
                  ),
                ),
          _ => const SizedBox.shrink(),
        };
      },
    );
  }
}

// ============================================================
// TAB 3: DISTRIBUTION (PIE CHART)
// ============================================================

class _DistributionTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SummaryCubit, SummaryState>(
      builder: (context, state) {
        return switch (state) {
          SummaryLoading() => const Center(child: CircularProgressIndicator()),
          SummaryError(:final message) => EmptyState(
              icon: Icons.error_outline_rounded,
              title: AppStrings.loadDataFailed,
              subtitle: message,
            ),
          SummaryLoaded(:final summary) => summary.expenseByCategory.isEmpty
              ? const EmptyState(
                  icon: Icons.pie_chart_rounded,
                  title: AppStrings.emptyDistributionTitle,
                  subtitle: AppStrings.emptyDistributionSub,
                )
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        AppStrings.distributionTitle,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        DateFormatter.formatMonthYear(DateTime.now()),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 20),

                      // Pie Chart
                      Semantics(
                        label: AppStrings.a11yExpenseChart,
                        child: ExpensePieChart(
                          data: summary.expenseByCategory,
                          totalExpense: summary.totalExpense,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Detail list
                      _CategoryDetailList(
                        data: summary.expenseByCategory,
                        total: summary.totalExpense,
                      ),
                    ],
                  ),
                ),
          _ => const SizedBox.shrink(),
        };
      },
    );
  }
}

// ============================================================
// SHARED WIDGETS
// ============================================================

/// Legend untuk chart (income & expense).
class _ChartLegend extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _LegendItem(color: AppColors.income, label: AppStrings.income),
        const SizedBox(width: 24),
        _LegendItem(color: AppColors.expense, label: AppStrings.expense),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendItem({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 12,
              ),
        ),
      ],
    );
  }
}

/// Card ringkasan total dari data trend.
class _TrendSummaryCards extends StatelessWidget {
  final List<dynamic> points;

  const _TrendSummaryCards({required this.points});

  @override
  Widget build(BuildContext context) {
    var totalIncome = 0;
    var totalExpense = 0;

    for (final p in points) {
      totalIncome += p.income as int;
      totalExpense += p.expense as int;
    }

    return Row(
      children: [
        Expanded(
          child: _MiniSummaryCard(
            label: AppStrings.totalIn,
            amount: totalIncome,
            color: AppColors.income,
            icon: Icons.arrow_downward_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _MiniSummaryCard(
            label: AppStrings.totalOut,
            amount: totalExpense,
            color: AppColors.expense,
            icon: Icons.arrow_upward_rounded,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _MiniSummaryCard(
            label: AppStrings.difference,
            amount: totalIncome - totalExpense,
            color: totalIncome >= totalExpense
                ? AppColors.income
                : AppColors.expense,
            icon: Icons.account_balance_rounded,
          ),
        ),
      ],
    );
  }
}

class _MiniSummaryCard extends StatelessWidget {
  final String label;
  final int amount;
  final Color color;
  final IconData icon;

  const _MiniSummaryCard({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(height: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 11,
                ),
          ),
          const SizedBox(height: 2),
          Text(
            CurrencyFormatter.formatCompact(amount.abs()),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// Tabel ringkasan per periode untuk tab Perbandingan.
class _PeriodSummaryTable extends StatelessWidget {
  final List<dynamic> points;

  const _PeriodSummaryTable({required this.points});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.detailPerPeriod, style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: borderColor),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: points.asMap().entries.map((entry) {
              final index = entry.key;
              final p = entry.value;
              final isLast = index == points.length - 1;
              final balance = (p.income as int) - (p.expense as int);
              final isPositive = balance >= 0;

              // ✅ FIX: Label berdasarkan tanggal, bukan "Periode X"
              final label = _formatPeriodLabel(p.date as DateTime, points);

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Text(
                          label,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const Spacer(),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '+${CurrencyFormatter.formatCompact(p.income as int)}',
                              style: const TextStyle(
                                color: AppColors.income,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '-${CurrencyFormatter.formatCompact(p.expense as int)}',
                              style: const TextStyle(
                                color: AppColors.expense,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${isPositive ? '+' : ''}${CurrencyFormatter.formatCompact(balance)}',
                          style: TextStyle(
                            color: isPositive
                                ? AppColors.income
                                : AppColors.expense,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isLast) Divider(height: 1, color: borderColor),
                ],
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  /// Format label periode berdasarkan konteks.
  String _formatPeriodLabel(DateTime date, List<dynamic> allPoints) {
    if (allPoints.length <= 1) return DateFormatter.formatShort(date);

    final firstDate = (allPoints.first.date as DateTime);
    final lastDate = (allPoints.last.date as DateTime);
    final diffDays = lastDate.difference(firstDate).inDays;

    if (diffDays <= 8) {
      // Weekly → nama hari + tanggal
      return DateFormatter.formatRelative(date);
    } else if (diffDays <= 35) {
      // Monthly → "Minggu 1", "Minggu 2"
      final weekNum = ((date.day - 1) / 7).floor() + 1;
      return AppStrings.weekNumber(weekNum);
    } else {
      // Yearly → nama bulan
      return DateFormatter.formatMonthYear(date);
    }
  }
}

/// Daftar detail kategori untuk tab Distribusi.
class _CategoryDetailList extends StatelessWidget {
  final Map<String, int> data;
  final int total;

  const _CategoryDetailList({
    required this.data,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final entries = data.entries.toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(AppStrings.detailPerCategory, style: theme.textTheme.titleMedium),
        const SizedBox(height: 10),
        ...entries.asMap().entries.map((entry) {
          final index = entry.key;
          final item = entry.value;
          final color =
              AppColors.chartPalette[index % AppColors.chartPalette.length];
          final percentage = total > 0 ? (item.value / total * 100) : 0.0;

          return Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Label row
                Row(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item.key,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Text(
                      CurrencyFormatter.format(item.value),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 42,
                      child: Text(
                        '${percentage.toStringAsFixed(1)}%',
                        style:
                            theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Progress bar
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: total > 0 ? item.value / total : 0,
                    backgroundColor:
                        isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 6,
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
