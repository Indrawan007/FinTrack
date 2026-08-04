import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DateFormatter', () {
    final testDate = DateTime(2024, 1, 15); // Senin, 15 Januari 2024
    final today = DateTime.now();
    final yesterday = DateTime.now().subtract(const Duration(days: 1));

    // ── formatFull ───────────────────────────────────────────

    group('formatFull()', () {
      test('should contain day name, date, month, year', () {
        final result = DateFormatter.formatFull(testDate);
        expect(result, contains('15'));
        expect(result, contains('Januari'));
        expect(result, contains('2024'));
      });

      test('should return non-empty string', () {
        expect(DateFormatter.formatFull(testDate).isNotEmpty, true);
      });
    });

    // ── formatShort ──────────────────────────────────────────

    group('formatShort()', () {
      test('should format as "d MMM yyyy"', () {
        final result = DateFormatter.formatShort(testDate);
        expect(result, contains('15'));
        expect(result, contains('Jan'));
        expect(result, contains('2024'));
      });
    });

    // ── formatMonthYear ──────────────────────────────────────

    group('formatMonthYear()', () {
      test('should return month and year only', () {
        final result = DateFormatter.formatMonthYear(testDate);
        expect(result, contains('Januari'));
        expect(result, contains('2024'));
        // Tidak boleh mengandung angka hari
        expect(result, isNot(contains('15')));
      });
    });

    // ── isToday ──────────────────────────────────────────────

    group('isToday()', () {
      test('should return true for today', () {
        expect(DateFormatter.isToday(today), true);
      });

      test('should return false for yesterday', () {
        expect(DateFormatter.isToday(yesterday), false);
      });

      test('should return false for past date', () {
        expect(DateFormatter.isToday(testDate), false);
      });
    });

    // ── isYesterday ──────────────────────────────────────────

    group('isYesterday()', () {
      test('should return true for yesterday', () {
        expect(DateFormatter.isYesterday(yesterday), true);
      });

      test('should return false for today', () {
        expect(DateFormatter.isYesterday(today), false);
      });
    });

    // ── formatRelative ───────────────────────────────────────

    group('formatRelative()', () {
      test('should return "Hari ini" for today', () {
        expect(DateFormatter.formatRelative(today), 'Hari ini');
      });

      test('should return "Kemarin" for yesterday', () {
        expect(DateFormatter.formatRelative(yesterday), 'Kemarin');
      });

      test('should return formatted date for older dates', () {
        final result = DateFormatter.formatRelative(testDate);
        expect(result, isNot('Hari ini'));
        expect(result, isNot('Kemarin'));
        expect(result.isNotEmpty, true);
      });
    });
  });
}
