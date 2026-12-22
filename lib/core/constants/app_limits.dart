/// Batas nilai yang dipakai validasi form.
///
/// Uang disimpan sebagai `INTEGER` (int64), tapi input yang kelewat besar
/// tetap harus ditolak di UI: salah ketik atau hasil tempel (paste) bisa
/// membuat total tidak masuk akal dan mempersulit pembacaan angka.
abstract class AppLimits {
  /// Nominal maksimum yang boleh dimasukkan: Rp 999.999.999.999 (~1 triliun).
  static const int maxAmount = 999999999999;

  /// Jumlah digit maksimum input nominal (`maxAmount` punya 12 digit).
  static const int maxAmountDigits = 12;
}
