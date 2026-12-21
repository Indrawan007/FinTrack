/// Pesan error yang muncul di UI (state cubit) dan pesan validasi usecase.
///
/// Dipisah dari `AppStrings` supaya teks yang sifatnya teknis (gagal
/// memuat/menyimpan) dan pesan `ArgumentError` di lapisan domain ada di satu
/// tempat, terpisah dari label layar.
abstract class ErrorStrings {
  // === Gagal memuat ===
  static const String loadBudget = 'Gagal memuat anggaran';
  static const String loadCategory = 'Gagal memuat kategori';
  static const String loadSummary = 'Gagal memuat ringkasan';
  static const String loadTransaction = 'Gagal memuat transaksi';
  static const String loadMoreTransaction = 'Gagal memuat transaksi berikutnya';
  static const String loadTrend = 'Gagal memuat data trend';

  // === Gagal menyimpan / menghapus ===
  static const String saveBudget = 'Gagal menyimpan anggaran';
  static const String deleteBudget = 'Gagal menghapus anggaran';
  static const String addCategory = 'Gagal menambahkan kategori';
  static const String deleteCategory = 'Gagal menghapus kategori';
  static const String saveTransaction = 'Gagal menyimpan transaksi';
  static const String addTransaction = 'Gagal menambahkan transaksi';
  static const String updateTransaction = 'Gagal memperbarui transaksi';
  static const String deleteTransaction = 'Gagal menghapus transaksi';

  // === Validasi di usecase (ArgumentError) ===
  static const String transactionAmountMustBePositive =
      'Jumlah transaksi harus lebih dari 0';
  static const String invalidTransactionId = 'ID transaksi tidak valid';
  static const String budgetLimitMustBePositive =
      'Limit anggaran harus lebih dari 0';
  static const String categoryNameRequired = 'Nama kategori tidak boleh kosong';
  static const String endDateBeforeStartDate =
      'Tanggal akhir harus setelah tanggal mulai';
  static const String categoryRequiredForNewBudget =
      'Kategori wajib dipilih untuk anggaran baru';
  static const String categoryRequired = 'Kategori harus dipilih';

  /// `"Gagal memuat anggaran: <error>"` untuk state error yang ditampilkan.
  static String withDetail(String message, Object error) => '$message: $error';
}
