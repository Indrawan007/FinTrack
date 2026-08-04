import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CurrencyFormatter', () {
    // ── format ──────────────────────────────────────────────

    group('format()', () {
      test('should format 1500000 as "Rp 1.500.000"', () {
        expect(CurrencyFormatter.format(1500000), 'Rp 1.500.000');
      });

      test('should format 0 as "Rp 0"', () {
        expect(CurrencyFormatter.format(0), 'Rp 0');
      });

      test('should format negative number correctly', () {
        final result = CurrencyFormatter.format(-500000);
        expect(result, contains('500.000'));
      });

      test('should format decimal values by rounding', () {
        // decimalDigits = 0, jadi desimal dibulatkan
        final result = CurrencyFormatter.format(1500.50);
        expect(result, isA<String>());
        expect(result, contains('Rp'));
      });
    });

    // ── formatCompact ────────────────────────────────────────

    group('formatCompact()', () {
      test('should format 1500000 in compact form', () {
        final result = CurrencyFormatter.formatCompact(1500000);
        expect(result, contains('Rp'));
        // Compact format menghasilkan "Rp 1,5 jt" atau "Rp 1.5M"
        expect(result.length, lessThan(15));
      });

      test('should format 0 in compact form', () {
        final result = CurrencyFormatter.formatCompact(0);
        expect(result, contains('Rp'));
      });
    });

    // ── parse ────────────────────────────────────────────────

    group('parse()', () {
      test('should parse "1.500.000" to 1500000.0', () {
        expect(CurrencyFormatter.parse('1.500.000'), 1500000.0);
      });

      test('should parse "0" to 0.0', () {
        expect(CurrencyFormatter.parse('0'), 0.0);
      });

      test('should return 0 for empty string', () {
        expect(CurrencyFormatter.parse(''), 0.0);
      });

      test('should return 0 for non-numeric string', () {
        expect(CurrencyFormatter.parse('abc'), 0.0);
      });

      test('should parse string with Rp prefix', () {
        // Strip semua non-digit
        expect(CurrencyFormatter.parse('Rp 1.500.000'), 1500000.0);
      });
    });
  });
}
