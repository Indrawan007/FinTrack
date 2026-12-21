import 'package:fintrack/core/utils/validator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validator.required', () {
    test('null dan string kosong ditolak', () {
      expect(Validator.required(null), isNotNull);
      expect(Validator.required(''), isNotNull);
      expect(Validator.required('   '), isNotNull);
    });

    test('teks biasa diterima', () {
      expect(Validator.required('Makan siang'), isNull);
    });
  });

  group('Validator.amount', () {
    test('menerima angka dengan pemisah ribuan', () {
      expect(Validator.amount('1.500.000'), isNull);
      expect(Validator.amount('2500'), isNull);
    });

    test('menolak nilai kosong', () {
      expect(Validator.amount(''), isNotNull);
      expect(Validator.amount(null), isNotNull);
    });

    test('menolak nol dan angka negatif', () {
      expect(Validator.amount('0'), isNotNull);
      expect(Validator.amount('-1000'), isNotNull);
    });

    test('menolak input bukan angka', () {
      expect(Validator.amount('abc'), isNotNull);
    });

    test('menolak nominal terlalu besar', () {
      expect(Validator.amount('1000000000000'), isNotNull);
    });
  });

  group('Validator.name', () {
    test('menolak nama kurang dari 2 karakter', () {
      expect(Validator.name('A'), isNotNull);
    });

    test('menolak nama lebih dari 50 karakter', () {
      expect(Validator.name('a' * 51), isNotNull);
    });

    test('menerima nama wajar', () {
      expect(Validator.name('Transportasi'), isNull);
    });
  });

  group('Validator.note', () {
    test('catatan opsional', () {
      expect(Validator.note(null), isNull);
      expect(Validator.note(''), isNull);
    });

    test('menolak catatan lebih dari 200 karakter', () {
      expect(Validator.note('a' * 201), isNotNull);
    });
  });

  group('Validator.requiredAmount', () {
    test('gabungan required + amount', () {
      expect(Validator.requiredAmount(''), isNotNull);
      expect(Validator.requiredAmount('abc'), isNotNull);
      expect(Validator.requiredAmount('50000'), isNull);
    });
  });
}
