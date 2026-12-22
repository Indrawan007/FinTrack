import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('id_ID');
  });

  group('DateFormatter.formatRelative', () {
    test('hari ini memakai label dari AppStrings', () {
      expect(DateFormatter.formatRelative(DateTime.now()), AppStrings.today);
    });

    test('kemarin memakai label dari AppStrings', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      expect(DateFormatter.formatRelative(yesterday), AppStrings.yesterday);
    });

    test('tanggal lain memakai format pendek', () {
      final old = DateTime(2026, 1, 5);
      final formatted = DateFormatter.formatRelative(old);

      expect(formatted, isNot(AppStrings.today));
      expect(formatted, isNot(AppStrings.yesterday));
      expect(formatted, contains('5'));
    });
  });

  group('DateFormatter.format*', () {
    final date = DateTime(2026, 1, 15, 14, 30);

    test('formatFull memuat nama hari dan bulan Indonesia', () {
      final formatted = DateFormatter.formatFull(date);

      expect(formatted, contains(', '));
      expect(formatted, endsWith('15 Januari 2026'));
    });

    test('formatShort memakai nama bulan singkat', () {
      expect(DateFormatter.formatShort(date), '15 Jan 2026');
    });

    test('formatMedium memakai nama bulan lengkap', () {
      expect(DateFormatter.formatMedium(date), '15 Januari 2026');
    });

    test('formatMonthYear hanya bulan dan tahun', () {
      expect(DateFormatter.formatMonthYear(date), 'Januari 2026');
    });

    test('formatNumeric memakai dd/MM/yyyy dengan nol di depan', () {
      expect(DateFormatter.formatNumeric(date), '15/01/2026');
      expect(
        DateFormatter.formatNumeric(DateTime(2026, 12, 5)),
        '05/12/2026',
      );
    });
  });

  group('DateFormatter.isToday / isYesterday', () {
    test('waktu berbeda di hari yang sama tetap dianggap hari ini', () {
      final now = DateTime.now();
      expect(
        DateFormatter.isToday(DateTime(now.year, now.month, now.day)),
        isTrue,
      );
      expect(
        DateFormatter.isToday(
          DateTime(now.year, now.month, now.day, 23, 59, 59),
        ),
        isTrue,
      );
    });

    test('kemarin bukan hari ini dan sebaliknya', () {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));

      expect(DateFormatter.isToday(yesterday), isFalse);
      expect(DateFormatter.isYesterday(yesterday), isTrue);
      expect(DateFormatter.isYesterday(DateTime.now()), isFalse);
    });
  });
}
