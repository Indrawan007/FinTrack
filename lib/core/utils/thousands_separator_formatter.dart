import 'package:flutter/services.dart';

/// Input formatter yang menambahkan pemisah ribuan saat user mengetik.
///
/// Contoh: mengetik `1500000` menghasilkan `1.500.000`.
///
/// Sebelumnya formatter ini diduplikasi di dua tempat
/// (`add_transaction_page.dart` dan `budget_form_fields.dart`) dengan
/// perilaku yang sama; sekarang satu implementasi dipakai bersama.
class ThousandsSeparatorFormatter extends TextInputFormatter {
  const ThousandsSeparatorFormatter();

  /// Format nilai utuh menjadi teks berpemisah ribuan.
  ///
  /// Dipakai untuk mengisi awal field saat mode edit:
  /// `format(25000)` → `'25.000'`.
  static String format(num value) {
    final digits = value.abs().round().toString();
    final buffer = StringBuffer();

    if (value < 0) buffer.write('-');

    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }

    return buffer.toString();
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;

    final cleaned = newValue.text.replaceAll('.', '');
    final parsed = int.tryParse(cleaned);
    if (parsed == null) return oldValue;

    final formatted = format(parsed);

    // Pertahankan posisi kursor berdasarkan **jumlah digit di kirinya**.
    // Dulu kursor selalu dilempar ke akhir, jadi menyunting di tengah angka
    // terasa melompat.
    final cursorOffset = newValue.selection.isValid
        ? newValue.selection.end.clamp(0, newValue.text.length)
        : newValue.text.length;
    final digitsBeforeCursor =
        newValue.text.substring(0, cursorOffset).replaceAll('.', '').length;

    var newOffset = formatted.length;
    if (digitsBeforeCursor == 0) {
      newOffset = 0;
    } else if (digitsBeforeCursor < cleaned.length) {
      var seen = 0;
      for (var i = 0; i < formatted.length; i++) {
        if (formatted[i] != '.') seen++;
        if (seen == digitsBeforeCursor) {
          newOffset = i + 1;
          break;
        }
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newOffset),
    );
  }
}
