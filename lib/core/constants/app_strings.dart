/// Semua string statis yang digunakan di aplikasi.
///
/// Sentralisasi string untuk memudahkan:
/// - Perubahan teks di satu tempat
/// - Persiapan lokalisasi (i18n) di masa depan
abstract class AppStrings {
  // === App ===
  static const String appName = 'FinTrack';

  // === Navigation ===
  static const String navHome = 'Beranda';
  static const String navHistory = 'Riwayat';
  static const String navSummary = 'Ringkasan';
  static const String navAnalytics = 'Analitik';
  static const String navBudget = 'Anggaran';

  // === Judul halaman ===
  static const String titleAnalytics = 'Analitik';
  static const String titleBudget = 'Anggaran';

  // === Budget / Anggaran ===
  static const String addBudget = 'Tambah Anggaran';
  static const String deleteBudget = 'Hapus Anggaran';
  static const String checkBudgetNotification = 'Cek Notifikasi';
  static const String budgetCheckDone = '✓ Pengecekan anggaran selesai';
  static const String budgetSaveFailed = 'Gagal menyimpan anggaran, coba lagi';
  static const String invalidDateRange =
      '⚠️  Tanggal akhir harus setelah tanggal mulai';

  /// Pesan konfirmasi hapus anggaran untuk kategori tertentu.
  static String deleteBudgetConfirm(String categoryName) =>
      'Hapus anggaran untuk kategori "$categoryName"?';

  // === Error & empty state ===
  static const String errorTitle = 'Terjadi Kesalahan';
  static const String seeAll = 'Lihat Semua';
  static const String retry = 'Coba Lagi';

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
  static const String transactionUpdated = 'Transaksi berhasil diperbarui';
  static const String transactionSaveFailed =
      'Gagal menyimpan transaksi, coba lagi';

  // === Validation ===
  static const String requiredField = 'Field ini wajib diisi';
  static const String invalidAmount = 'Masukkan jumlah yang valid';
  static const String amountMustBePositive = 'Jumlah harus lebih dari 0';
  static const String selectCategoryFirst = '⚠️  Pilih kategori terlebih dahulu';
  static const String amountRequired = 'Jumlah wajib diisi';
  static const String amountTooLarge = 'Jumlah terlalu besar';
  static const String nameRequired = 'Nama wajib diisi';
  static const String nameMinLength = 'Nama minimal 2 karakter';
  static const String nameMaxLength = 'Nama maksimal 50 karakter';
  static const String noteMaxLength = 'Catatan maksimal 200 karakter';
}
