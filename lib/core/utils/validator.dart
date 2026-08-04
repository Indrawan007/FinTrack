/// Kumpulan validator untuk form input.
///
/// Semua method mengembalikan [String?]:
/// - `null` = valid
/// - `String` = pesan error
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
      return 'Field ini wajib diisi';
    }
    return null;
  }

  /// Validasi jumlah uang (harus lebih dari 0).
  static String? amount(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Jumlah wajib diisi';
    }

    // Hapus separator ribuan
    final cleaned = value.replaceAll('.', '').replaceAll(',', '');
    final parsed = double.tryParse(cleaned);

    if (parsed == null) return 'Masukkan angka yang valid';
    if (parsed <= 0) return 'Jumlah harus lebih dari 0';
    if (parsed > 999999999999) return 'Jumlah terlalu besar';

    return null;
  }

  /// Validasi nama (min 2 karakter, max 50).
  static String? name(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Nama wajib diisi';
    }
    if (value.trim().length < 2) {
      return 'Nama minimal 2 karakter';
    }
    if (value.trim().length > 50) {
      return 'Nama maksimal 50 karakter';
    }
    return null;
  }

  /// Validasi catatan (opsional, max 200 karakter).
  static String? note(String? value) {
    if (value != null && value.length > 200) {
      return 'Catatan maksimal 200 karakter';
    }
    return null;
  }

  /// Kombinasi validasi: required + amount.
  static String? requiredAmount(String? value) {
    return required(value) ?? amount(value);
  }
}
