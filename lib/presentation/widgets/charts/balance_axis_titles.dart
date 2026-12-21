import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../domain/entities/trend_entity.dart';

/// Judul sumbu untuk grafik batang pemasukan vs pengeluaran.
///
/// Label bawah mendeteksi sendiri rentang data (mingguan/bulanan/tahunan)
/// dari jarak tanggal titik pertama dan terakhir.
abstract class BalanceAxisTitles {
  /// Sumbu bawah: nama hari, "M1"..., atau nama bulan singkat.
  static AxisTitles bottom({
    required List<TrendPoint> points,
    required Color labelColor,
  }) {
    return AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 28,
        getTitlesWidget: (value, meta) {
          final index = value.toInt();
          if (index < 0 || index >= points.length) {
            return const SizedBox.shrink();
          }

          final label = formatLabel(points[index].date, points);

          return Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              label,
              style: TextStyle(
                color: labelColor,
                fontSize: 10,
                fontWeight: FontWeight.w500,
              ),
            ),
          );
        },
      ),
    );
  }

  /// Sumbu kiri: nominal ringkas; label 0 & maksimum disembunyikan.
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
          return Text(
            CurrencyFormatter.formatCompact(value),
            style: TextStyle(
              color: labelColor,
              fontSize: 9,
            ),
            textAlign: TextAlign.right,
          );
        },
      ),
    );
  }

  /// Format label sumbu X sesuai rentang data.
  ///
  /// - ≤ 8 hari  → nama hari ("Sen")
  /// - ≤ 35 hari → nomor minggu ("M1")
  /// - lebih     → nama bulan ("Jan")
  static String formatLabel(DateTime date, List<TrendPoint> points) {
    if (points.length <= 1) return '${date.day}/${date.month}';

    final firstDate = points.first.date;
    final lastDate = points.last.date;
    final diffDays = lastDate.difference(firstDate).inDays;

    if (diffDays <= 8) {
      const days = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
      return days[(date.weekday - 1) % 7];
    } else if (diffDays <= 35) {
      final weekNum = ((date.day - 1) / 7).floor() + 1;
      return 'M$weekNum';
    } else {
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
      return months[(date.month - 1) % 12];
    }
  }
}
