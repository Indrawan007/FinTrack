import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/trend_entity.dart';

/// Judul sumbu (label bawah & kiri) untuk grafik trend.
///
/// Dipisah dari `trend_line_chart.dart` supaya file chart hanya mengurus data
/// dan interaksi sentuh.
abstract class TrendAxisTitles {
  /// Sumbu bawah: label tanggal/periode sesuai [dateRange].
  static AxisTitles bottom({
    required List<TrendPoint> points,
    required DateRange dateRange,
    required Color labelColor,
  }) {
    return AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        interval: 1,
        reservedSize: 32,
        getTitlesWidget: (value, meta) => _bottomLabel(
          index: value.toInt(),
          points: points,
          dateRange: dateRange,
          labelColor: labelColor,
        ),
      ),
    );
  }

  /// Sumbu kiri: nominal ringkas. Label 0 dan nilai maksimum disembunyikan
  /// agar tidak terpotong tepi chart.
  static AxisTitles left({
    required double maxValue,
    required Color labelColor,
  }) {
    return AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 56,
        interval: maxValue > 0 ? maxValue / 4 : 250.0,
        getTitlesWidget: (value, meta) {
          if (value == 0 || value == meta.max) {
            return const SizedBox.shrink();
          }
          return Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Text(
              CurrencyFormatter.formatCompact(value),
              style: TextStyle(
                color: labelColor,
                fontSize: 9,
              ),
              textAlign: TextAlign.right,
            ),
          );
        },
      ),
    );
  }

  static Widget _bottomLabel({
    required int index,
    required List<TrendPoint> points,
    required DateRange dateRange,
    required Color labelColor,
  }) {
    if (index < 0 || index >= points.length) {
      return const SizedBox.shrink();
    }

    final date = points[index].date;
    String label;

    switch (dateRange) {
      case DateRange.weekly:
        // "Sen", "Sel", "Rab", dst.
        const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
        label = days[(date.weekday - 1) % 7];
        break;

      case DateRange.monthly:
        // "M1", "M2" — nomor minggu dihitung dari tanggal awal bulan.
        final weekNum = ((date.day - 1) / 7).floor() + 1;
        label = 'M$weekNum';
        break;

      case DateRange.yearly:
        const months = [
          'Jan',
          'Feb',
          'Mar',
          'Apr',
          'Mei',
          'Jun',
          'Jul',
          'Agu',
          'Sep',
          'Okt',
          'Nov',
          'Des',
        ];
        label = months[(date.month - 1) % 12];
        break;

      default:
        label = '${index + 1}';
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(
        label,
        style: TextStyle(
          color: labelColor,
          fontSize: 10,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }
}
