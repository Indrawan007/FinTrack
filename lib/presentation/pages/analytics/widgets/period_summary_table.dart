import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/trend_entity.dart';

/// Tabel ringkasan per periode untuk tab Perbandingan.
class PeriodSummaryTable extends StatelessWidget {
  final List<TrendPoint> points;

  const PeriodSummaryTable({
    super.key,
    required this.points,
  });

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
              final balance = p.income - p.expense;
              final isPositive = balance >= 0;

              final label = _formatPeriodLabel(p.date, points);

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
                              '+${CurrencyFormatter.formatCompact(p.income)}',
                              style: const TextStyle(
                                color: AppColors.income,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Text(
                              '-${CurrencyFormatter.formatCompact(p.expense)}',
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
  String _formatPeriodLabel(DateTime date, List<TrendPoint> allPoints) {
    if (allPoints.length <= 1) return DateFormatter.formatShort(date);

    final firstDate = allPoints.first.date;
    final lastDate = allPoints.last.date;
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
