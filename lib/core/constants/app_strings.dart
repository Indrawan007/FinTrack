/// Semua string statis yang digunakan di aplikasi.
///
/// Sentralisasi string untuk memudahkan:
/// - Perubahan teks di satu tempat
/// - Persiapan lokalisasi (i18n) di masa depan
abstract class AppStrings {
  // === App ===
  static const String appName = 'FinTrack';
  static const String appTagline = 'Kelola Keuanganmu dengan Mudah';

  // === Navigation ===
  static const String navHome = 'Beranda';
  static const String navHistory = 'Riwayat';
  static const String navSummary = 'Ringkasan';
  static const String navCategory = 'Kategori';

  // === Actions ===
  static const String addTransaction = 'Tambah Transaksi';
  static const String editTransaction = 'Edit Transaksi';
  static const String deleteTransaction = 'Hapus Transaksi';
  static const String save = 'Simpan';
  static const String cancel = 'Batal';
  static const String delete = 'Hapus';

  // === Labels ===
  static const String amount = 'Jumlah';
  static const String category = 'Kategori';
  static const String note = 'Catatan';
  static const String date = 'Tanggal';
  static const String type = 'Jenis';
  static const String income = 'Pemasukan';
  static const String expense = 'Pengeluaran';
  static const String balance = 'Saldo';
  static const String totalIncome = 'Total Pemasukan';
  static const String totalExpense = 'Total Pengeluaran';

  // === Messages ===
  static const String emptyTransaction = 'Belum ada transaksi';
  static const String emptyTransactionSub = 'Mulai catat keuanganmu sekarang!';
  static const String confirmDelete = 'Yakin ingin menghapus transaksi ini?';
  static const String deleteWarning = 'Tindakan ini tidak dapat dibatalkan.';
  static const String transactionAdded = 'Transaksi berhasil ditambahkan';
  static const String transactionDeleted = 'Transaksi berhasil dihapus';

  // === Validation ===
  static const String requiredField = 'Field ini wajib diisi';
  static const String invalidAmount = 'Masukkan jumlah yang valid';
  static const String amountMustBePositive = 'Jumlah harus lebih dari 0';
}
