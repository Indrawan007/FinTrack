import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/domain/entities/trend_entity.dart';
import 'package:fintrack/presentation/widgets/charts/trend_line_series.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// TrendLineSeries adalah kumpulan fungsi murni: cukup dicek nilai
/// kembaliannya tanpa membangun widget tree.
void main() {
  final points = [
    TrendPoint(date: DateTime(2026, 12, 1), income: 100000, expense: 40000),
    TrendPoint(date: DateTime(2026, 12, 2), income: 250000, expense: 75000),
  ];

  group('TrendLineSeries.spots', () {
    test('memetakan pemasukan ke sumbu X sesuai urutan titik', () {
      final spots = TrendLineSeries.spots(points, income: true);

      expect(spots, hasLength(2));
      expect(spots[0].x, 0);
      expect(spots[0].y, 100000);
      expect(spots[1].x, 1);
      expect(spots[1].y, 250000);
    });

    test('memetakan pengeluaran saat income: false', () {
      final spots = TrendLineSeries.spots(points, income: false);

      expect(spots.map((spot) => spot.y), [40000, 75000]);
    });

    test('daftar kosong menghasilkan tanpa titik', () {
      expect(TrendLineSeries.spots(const [], income: true), isEmpty);
    });
  });

  group('TrendLineSeries.line', () {
    final spots = TrendLineSeries.spots(points, income: true);

    test('memakai warna, kurva, dan area gradient yang diminta', () {
      final line = TrendLineSeries.line(
        spots: spots,
        color: AppColors.income,
        touchedIndex: null,
      );

      expect(line.spots, spots);
      expect(line.color, AppColors.income);
      expect(line.isCurved, isTrue);
      expect(line.belowBarData.show, isTrue);
      expect(line.dotData.show, isTrue);
    });

    test('titik aktif digambar lebih besar dari titik biasa', () {
      final line = TrendLineSeries.line(
        spots: spots,
        color: AppColors.expense,
        touchedIndex: 1,
      );

      final painter = line.dotData.getDotPainter;
      final active = painter(spots[1], 0.5, line, 1) as FlDotCirclePainter;
      final normal = painter(spots[0], 0.5, line, 0) as FlDotCirclePainter;

      expect(active.radius, greaterThan(normal.radius));
      expect(active.color, AppColors.expense);
      expect(normal.color, AppColors.expense);
    });
  });

  group('TrendLineSeries.tooltipItems', () {
    test('seri indeks 0 diberi label masuk, selain itu keluar', () {
      final line = TrendLineSeries.line(
        spots: TrendLineSeries.spots(points, income: true),
        color: AppColors.income,
        touchedIndex: 0,
      );

      final items = TrendLineSeries.tooltipItems([
        LineBarSpot(line, 0, line.spots[0]),
        LineBarSpot(line, 1, line.spots[1]),
      ]);

      expect(items, hasLength(2));
      expect(items[0].text, contains('▲ Masuk'));
      expect(items[1].text, contains('▼ Keluar'));
      expect(items[0].textStyle.color, AppColors.income);
      expect(items[1].textStyle.color, AppColors.expense);
      expect(items[0].textStyle.fontWeight, FontWeight.w600);
    });
  });
}
