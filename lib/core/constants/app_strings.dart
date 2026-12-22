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

  // === Label umum ===
  static const String today = 'Hari ini';
  static const String yesterday = 'Kemarin';
  static const String unknownCategory = 'Tanpa kategori';

  // === Labels ===
  static const String amount = 'Jumlah';
  static const String category = 'Kategori';
  static const String note = 'Catatan';
  static const String date = 'Tanggal';
  static const String type = 'Jenis';
  static const String income = 'Pemasukan';
  static const String expense = 'Pengeluaran';
  static const String totalIncome = 'Total Pemasukan';
  static const String totalExpense = 'Total Pengeluaran';

  // === Messages ===
  static const String emptyTransaction = 'Belum ada transaksi';
  static const String emptyTransactionSub = 'Mulai catat keuanganmu sekarang!';
  static const String confirmDelete = 'Yakin ingin menghapus transaksi ini?';
  static const String transactionAdded = 'Transaksi berhasil ditambahkan';
  static const String transactionDeleted = 'Transaksi berhasil dihapus';
  static const String transactionUpdated = 'Transaksi berhasil diperbarui';
  static const String transactionSaveFailed =
      'Gagal menyimpan transaksi, coba lagi';

  // === Aksesibilitas (Semantics) ===
  /// Label pembaca layar untuk grafik garis trend.
  static const String a11yTrendChart =
      'Grafik tren pemasukan dan pengeluaran per periode';

  /// Label pembaca layar untuk grafik batang perbandingan.
  static const String a11yBalanceChart =
      'Grafik batang perbandingan pemasukan dan pengeluaran';

  /// Label pembaca layar untuk diagram distribusi pengeluaran.
  static const String a11yExpenseChart =
      'Diagram distribusi pengeluaran per kategori';

  // === Budget (UI) ===
  static const String editBudget = 'Edit Anggaran';
  static const String editBudgetSub = 'Perbarui anggaran yang ada';
  static const String addBudgetSub = 'Tetapkan batas pengeluaran per kategori';
  static const String budgetCategoryLabel = 'Kategori Pengeluaran';
  static const String budgetLimitLabel = 'Batas Anggaran';
  static const String budgetRangeLabel = 'Rentang Waktu';
  static const String updateAction = 'Perbarui';
  static const String editAction = 'Edit';
  static const String budgetOverLabel = 'Melebihi';
  static const String budgetNearLabel = 'Hampir';
  static const String budgetEnded = 'Berakhir';
  static const String noExpenseCategory = 'Belum ada kategori pengeluaran.';
  static const String enterAmount = 'Masukkan jumlah';
  static const String fromLabel = 'Dari';
  static const String toLabel = 'Sampai';
  static const String quickAmounts = 'Nominal Cepat';
  static const String thisWeek = 'Minggu ini';
  static const String thisMonth = 'Bulan ini';
  static const String threeMonths = '3 Bulan';
  static const String oneYear = '1 Tahun';

  /// `"67,4% digunakan"` untuk progress anggaran.
  static String budgetUsedPercent(String percent) => '$percent% digunakan';

  /// `"Rp 250.000 dari Rp 500.000"` pada kartu anggaran.
  static String budgetSpentOf(String spent, String limit) =>
      '$spent dari $limit';

  /// `"Lebih: Rp 50.000"` saat pemakaian melewati limit.
  static String budgetOverAmount(String amount) => 'Lebih: $amount';

  /// `"Sisa: Rp 50.000"` saat anggaran masih tersisa.
  static String budgetRemaining(String amount) => 'Sisa: $amount';

  /// `"12 hari lagi"` untuk sisa masa berlaku anggaran.
  static String budgetDaysLeft(int days) => '$days hari lagi';

  /// Label minggu pada tabel ringkasan analitik (`"Minggu 3"`).
  static String weekNumber(int week) => 'Minggu $week';

  /// `"Durasi: 31 hari"` untuk rentang tanggal yang dipilih.
  static String durationDays(int days) => 'Durasi: $days hari';

  // === Pengaturan ===
  static const String titleSettings = 'Pengaturan';
  static const String settingsAppearance = 'Tampilan';
  static const String settingsExport = 'Ekspor Laporan';
  static const String settingsData = 'Data & Backup';
  static const String settingsAbout = 'Tentang Aplikasi';
  static const String exportPdf = 'Export ke PDF';
  static const String exportPdfSub =
      'Laporan keuangan bulan ini dalam format PDF';
  static const String exportExcel = 'Export ke Excel';
  static const String exportExcelSub =
      'Data transaksi dalam format spreadsheet (.xlsx)';
  static const String backupData = 'Backup Data';
  static const String backupDataSub = 'Simpan backup database ke perangkat';
  static const String restoreData = 'Restore Data';
  static const String restoreDataSub = 'Pulihkan data dari file backup (.db)';
  static const String aboutSub =
      'Versi 1.0.0 • Aplikasi Pencatatan Keuangan Offline';
  static const String exportPeriodTitle = 'Pilih Periode Ekspor';
  static const String export = 'Ekspor';

  /// `"Data Juni 2026 terlalu besar (5.120 baris, maksimal 5.000)."`.
  static String exportTooManyRows(int rows, int max) =>
      'Data terlalu besar ($rows baris, maksimal $max). '
      'Pilih bulan lain atau hapus sebagian data.';
  static const String preparingPdf = 'Menyiapkan laporan PDF...';
  static const String preparingExcel = 'Menyiapkan file Excel...';
  static const String creatingBackup = 'Membuat backup...';
  static const String restoringData = 'Memulihkan data...';
  static const String exportFailed = 'Export gagal';
  static const String restoreConfirmMessage =
      'Semua data saat ini akan diganti dengan data backup. '
      'Yakin ingin melanjutkan?';
  static const String restore = 'Restore';
  static const String restartRequired = 'Restart Diperlukan';
  static const String restoreSuccessMessage =
      'Restore berhasil! Silakan tutup dan buka kembali aplikasi untuk '
      'memuat data yang dipulihkan.';
  static const String ok = 'OK';
  static const String followSystem = 'Ikuti Sistem';
  static const String themeLight = 'Mode Terang';
  static const String themeDark = 'Mode Gelap';

  // === Analitik ===
  static const String analyticsTabTrend = 'Trend';
  static const String analyticsTabComparison = 'Perbandingan';
  static const String analyticsTabDistribution = 'Distribusi';
  static const String loadDataFailed = 'Gagal memuat data';
  static const String noData = 'Belum ada data';
  static const String emptyTrendSub = 'Tambah transaksi untuk melihat trend';
  static const String emptyComparisonSub =
      'Tambah transaksi untuk melihat perbandingan';
  static const String emptyDistributionTitle = 'Belum ada pengeluaran';
  static const String emptyDistributionSub =
      'Catat pengeluaran untuk melihat distribusi';
  static const String trendTitle = 'Trend Keuangan';
  static const String trendSubtitle = 'Perbandingan pemasukan & pengeluaran';
  static const String comparisonTitle = 'Perbandingan Per Periode';
  static const String comparisonSubtitle = 'Income (hijau) vs Expense (merah)';
  static const String distributionTitle = 'Distribusi Pengeluaran';
  static const String totalIn = 'Total Masuk';
  static const String totalOut = 'Total Keluar';
  static const String difference = 'Selisih';
  static const String detailPerPeriod = 'Detail Per Periode';
  static const String detailPerCategory = 'Detail Kategori';

  // === Placeholder & label sekunder ===
  static const String noBudgetYet = 'Belum Ada Anggaran';
  static const String noBudgetYetSub =
      'Tetapkan anggaran per kategori untuk mengontrol pengeluaran';
  static const String createBudget = 'Buat Anggaran';
  static const String noSummaryYet = 'Belum Ada Data';
  static const String noSummaryYetSub =
      'Mulai catat transaksi untuk melihat ringkasan';
  static const String chartNoData = 'Tidak ada data';
  static const String chartNoExpenseData = 'Belum ada data pengeluaran';
  static const String perWeek = 'Per Minggu';
  static const String perDay = 'Per Hari';
  static const String budgetExpiredTitle = 'Anggaran Berakhir';
  static String budgetExpiredCount(int count) =>
      '$count anggaran telah selesai';
  static const String understoodThanks = 'Mengerti, Terima Kasih!';
  static const String noteHint = 'Contoh: Makan siang di kantin';

  // === Validation ===
  static const String requiredField = 'Field ini wajib diisi';
  static const String invalidAmount = 'Masukkan jumlah yang valid';
  static const String amountMustBePositive = 'Jumlah harus lebih dari 0';
  static const String selectCategoryFirst =
      '⚠️  Pilih kategori terlebih dahulu';
  static const String amountRequired = 'Jumlah wajib diisi';
  static const String amountTooLarge = 'Jumlah terlalu besar';
  static const String nameRequired = 'Nama wajib diisi';
  static const String nameMinLength = 'Nama minimal 2 karakter';
  static const String nameMaxLength = 'Nama maksimal 50 karakter';
  static const String noteMaxLength = 'Catatan maksimal 200 karakter';

  // === Beranda ===
  static const String recentTransactions = 'Transaksi Terakhir';
  static const String tapPlusToAdd = 'Tap tombol + untuk menambahkan';
  static const String seeAllHint = 'Buka halaman Riwayat untuk melihat semua';
  static String showingRecentTransactions(int count) =>
      'Menampilkan $count transaksi terbaru';
  static String transactionsThisMonth(int count) =>
      '$count transaksi bulan ini';
  static String seeOtherTransactions(int count) =>
      'Lihat $count Transaksi Lainnya';

  // === Ringkasan (tab Beranda) ===
  /// Judul bagian detail kategori di tab Ringkasan.
  static const String summaryDetailTitle = 'Detail per Kategori';

  /// Label saldo kartu ringkasan Beranda.
  static const String summaryBalanceThisMonth = 'Saldo Bulan Ini';

  // === Anggaran: banner & pratinjau ===
  /// `"2 kategori melebihi anggaran!"` di atas daftar anggaran.
  static String budgetOverCount(int count) =>
      '$count kategori melebihi anggaran!';

  /// `"3 kategori mendekati batas."` di atas daftar anggaran.
  static String budgetNearLimitCount(int count) =>
      '$count kategori mendekati batas.';

  /// Judul pratinjau estimasi pengeluaran di sheet anggaran.
  static const String budgetPreviewTitle = 'Estimasi Pengeluaran';

  // === Pengaturan: hasil ekspor ===
  static const String exportPdfFailed = 'Export PDF gagal';
  static const String exportExcelFailed = 'Export Excel gagal';

  // === Form transaksi ===

  /// Pesan saat daftar kategori gagal dimuat di form transaksi.
  static String categoryLoadFailed(String message) =>
      'Gagal memuat kategori: $message';

  /// Pesan saat belum ada kategori untuk tipe transaksi terpilih.
  static String noCategoryForType(String typeLabel) =>
      'Belum ada kategori ${typeLabel.toLowerCase()}. '
      'Tambahkan di menu Kategori terlebih dahulu.';
}
