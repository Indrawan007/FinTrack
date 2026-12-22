import 'package:fintrack/core/utils/thousands_separator_formatter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Formatter pemisah ribuan: hasil format & posisi kursor.
void main() {
  const formatter = ThousandsSeparatorFormatter();

  TextEditingValue value(String text, int? cursor) {
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: cursor ?? text.length),
    );
  }

  group('format', () {
    test('menambahkan titik tiap tiga digit', () {
      expect(ThousandsSeparatorFormatter.format(0), '0');
      expect(ThousandsSeparatorFormatter.format(999), '999');
      expect(ThousandsSeparatorFormatter.format(1000), '1.000');
      expect(ThousandsSeparatorFormatter.format(1500000), '1.500.000');
      expect(ThousandsSeparatorFormatter.format(-25000), '-25.000');
    });
  });

  group('formatEditUpdate', () {
    test('mengetik di akhir menghasilkan teks berpemisah', () {
      final result = formatter.formatEditUpdate(
        value('150000', 6),
        value('1500000', 7),
      );

      expect(result.text, '1.500.000');
      expect(result.selection.baseOffset, result.text.length);
    });

    test('kursor tetap setelah digit yang sedang disunting', () {
      // User mengetik '9' di tengah: "1500|0000" → digit di kiri = 4.
      final result = formatter.formatEditUpdate(
        value('1.500.000', 5),
        value('15009000', 4),
      );

      expect(result.text, '15.009.000');
      // Empat digit pertama: 1,5,0,0 → kursor setelah '0' ke-4 (offset 5).
      expect(result.selection.baseOffset, 5);
    });

    test('mengosongkan field tidak menambah apa pun', () {
      final result = formatter.formatEditUpdate(
        value('1.000', 5),
        value('', 0),
      );

      expect(result.text, '');
    });

    test('kursor di awal tetap di awal', () {
      final result = formatter.formatEditUpdate(
        value('1.000', 5),
        value('1000', 0),
      );

      expect(result.text, '1.000');
      expect(result.selection.baseOffset, 0);
    });
  });
}
