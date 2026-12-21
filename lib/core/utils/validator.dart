import 'package:fintrack/core/constants/app_strings.dart';

/// Kumpulan validator untuk form input.
///
/// Semua method mengembalikan [String?]:
/// - `null` = valid
/// - `String` = pesan error
///
/// Pesan error diambil dari [AppStrings] supaya teks validasi tidak
/// punya dua sumber (dulu util ini menulis teksnya sendiri, berbeda
/// dengan yang dipakai form).
///
/// Penggunaan:
/// ```dart
/// TextFormField(
///   validator: Validator.required,
/// )
/// ```
abstract class Validator {
  /// Field tidak boleh kosong.
  static String? required(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.requiredField;
    }
    return null;
  }

  /// Validasi jumlah uang (harus lebih dari 0).
  static String? amount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.amountRequired;
    }

    // Hapus separator ribuan
    final cleaned = value.replaceAll('.', '').replaceAll(',', '');
    final parsed = double.tryParse(cleaned);

    if (parsed == null) return AppStrings.invalidAmount;
    if (parsed <= 0) return AppStrings.amountMustBePositive;
    if (parsed > 999999999999) return AppStrings.amountTooLarge;

    return null;
  }

  /// Validasi nama (min 2 karakter, max 50).
  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return AppStrings.nameRequired;
    }
    if (value.trim().length < 2) {
      return AppStrings.nameMinLength;
    }
    if (value.trim().length > 50) {
      return AppStrings.nameMaxLength;
    }
    return null;
  }

  /// Validasi catatan (opsional, max 200 karakter).
  static String? note(String? value) {
    if (value != null && value.length > 200) {
      return AppStrings.noteMaxLength;
    }
    return null;
  }

  /// Kombinasi validasi: required + amount.
  static String? requiredAmount(String? value) {
    return required(value) ?? amount(value);
  }
}
