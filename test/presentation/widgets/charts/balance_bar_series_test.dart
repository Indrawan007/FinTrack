import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/domain/entities/trend_entity.dart';
import 'package:fintrack/presentation/widgets/charts/balance_bar_series.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final points = [
    TrendPoint(date: DateTime(2026, 12, 1), income: 100000, expense: 40000),
    TrendPoint(date: DateTime(2026, 12, 2), income: 250000, expense: 75000),
  ];

  group('BalanceBarSeries.groups', () {
    test('satu group dua rod per periode', () {
      final groups = BalanceBarSeries.groups(points, touchedGroupIndex: -1);

      expect(groups, hasLength(2));
      expect(groups[0].x, 0);
      expect(groups[0].barRods, hasLength(2));
      expect(groups[0].barRods[0].toY, 100000);
      expect(groups[0].barRods[1].toY, 40000);
      // Tidak ada tooltip yang dipaksa tampil saat tidak disentuh.
      expect(groups[0].showingTooltipIndicators, isEmpty);
    });

    test('group yang disentuh memunculkan tooltip kedua rod', () {
      final groups = BalanceBarSeries.groups(points, touchedGroupIndex: 1);

      expect(groups[0].showingTooltipIndicators, isEmpty);
      expect(groups[1].showingTooltipIndicators, [0, 1]);
    });

    test('daftar kosong menghasilkan tanpa group', () {
      expect(
        BalanceBarSeries.groups(const [], touchedGroupIndex: 0),
        isEmpty,
      );
    });
  });

  group('BalanceBarSeries.rod', () {
    test('rod yang disentuh lebih pekat dari yang tidak', () {
      final normal = BalanceBarSeries.rod(
        value: 1000,
        color: AppColors.income,
        isTouched: false,
      );
      final touched = BalanceBarSeries.rod(
        value: 1000,
        color: AppColors.income,
        isTouched: true,
      );

      expect(normal.width, 12);
      expect(touched.color!.a, greaterThan(normal.color!.a));
      expect(
        touched.gradient!.colors.last.a,
        greaterThan(normal.gradient!.colors.last.a),
      );
    });
  });

  group('BalanceBarSeries.tooltipItem', () {
    final rod = BalanceBarSeries.rod(
      value: 1500000,
      color: AppColors.income,
      isTouched: true,
    );

    test('rod indeks 0 diberi label masuk', () {
      final item = BalanceBarSeries.tooltipItem(rod: rod, rodIndex: 0);

      expect(item.text, contains('▲ Masuk'));
      expect(item.text, contains('1,5'));
      expect(item.textStyle.color, AppColors.income);
      expect(item.textStyle.fontSize, 11);
    });

    test('rod indeks lain diberi label keluar', () {
      final item = BalanceBarSeries.tooltipItem(rod: rod, rodIndex: 1);

      expect(item.text, contains('▼ Keluar'));
      expect(item.textStyle.color, AppColors.expense);
    });
  });
}
