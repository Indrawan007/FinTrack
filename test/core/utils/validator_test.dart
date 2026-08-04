import 'package:flutter_test/flutter_test.dart';
import 'package:fintrack/core/utils/validator.dart';

void main() {
  group('Validator', () {
    // ── required ─────────────────────────────────────────────

    group('required()', () {
      test('should return null for non-empty string', () {
        expect(Validator.required('hello'), isNull);
      });

      test('should return error for empty string', () {
        expect(Validator.required(''), isNotNull);
      });

      test('should return error for null', () {
        expect(Validator.required(null), isNotNull);
      });

      test('should return error for whitespace only', () {
        expect(Validator.required('   '), isNotNull);
      });
    });

    // ── amount ───────────────────────────────────────────────

    group('amount()', () {
      test('should return null for valid positive amount', () {
        expect(Validator.amount('50000'), isNull);
      });

      test('should return null for formatted amount (with dots)', () {
        expect(Validator.amount('1.500.000'), isNull);
      });

      test('should return error for zero', () {
        expect(Validator.amount('0'), isNotNull);
      });

      test('should return error for negative', () {
        expect(Validator.amount('-1000'), isNotNull);
      });

      test('should return error for empty', () {
        expect(Validator.amount(''), isNotNull);
      });

      test('should return error for null', () {
        expect(Validator.amount(null), isNotNull);
      });

      test('should return error for non-numeric', () {
        expect(Validator.amount('abc'), isNotNull);
      });

      test('should return error for amount too large', () {
        expect(Validator.amount('9999999999999'), isNotNull);
      });
    });

    // ── name ─────────────────────────────────────────────────

    group('name()', () {
      test('should return null for valid name', () {
        expect(Validator.name('Makanan'), isNull);
      });

      test('should return error for single char', () {
        expect(Validator.name('A'), isNotNull);
      });

      test('should return null for exactly 2 chars', () {
        expect(Validator.name('AB'), isNull);
      });

      test('should return error for more than 50 chars', () {
        expect(Validator.name('A' * 51), isNotNull);
      });

      test('should return error for empty', () {
        expect(Validator.name(''), isNotNull);
      });
    });

    // ── note ─────────────────────────────────────────────────

    group('note()', () {
      test('should return null for empty note (opsional)', () {
        expect(Validator.note(''), isNull);
        expect(Validator.note(null), isNull);
      });

      test('should return null for valid note', () {
        expect(Validator.note('Makan siang di kantin'), isNull);
      });

      test('should return error for note > 200 chars', () {
        expect(Validator.note('A' * 201), isNotNull);
      });
    });
  });
}
