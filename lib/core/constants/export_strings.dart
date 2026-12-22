import 'app_strings.dart';

/// Teks yang tercetak di dokumen ekspor (PDF & Excel).
///
/// Dipisah dari [AppStrings] karena ini isi dokumen, bukan teks layar, dan
/// dipakai bersama oleh `PdfReportBuilder` dan `ExcelReportBuilder` supaya
/// judul kolom tidak berbeda antar format.
abstract class ExportStrings {
  // === Identitas laporan ===
  static const String appName = 'FinTrack';
  static const String reportTitle = 'Laporan Keuangan';
  static const String reportTitleUpper = 'LAPORAN KEUANGAN FINTRACK';
  static const String footer = 'FinTrack - Laporan Keuangan Offline';

  // === Kolom tabel transaksi ===
  static const String colNumber = 'No';
  static const String colDate = 'Tanggal';
  static const String colCategory = 'Kategori';
  static const String colNote = 'Catatan';
  static const String colType = 'Jenis';
  static const String colAmount = 'Jumlah';
  static const String colAmountRp = 'Jumlah (Rp)';

  // === Isi kolom jenis ===
  static const String typeIn = 'Masuk';
  static const String typeOut = 'Keluar';
  static const String typeIncome = AppStrings.income;
  static const String typeExpense = AppStrings.expense;

  // === Ringkasan ===
  static const String totalIncome = 'Total Pemasukan';
  static const String totalExpense = 'Total Pengeluaran';
  static const String balance = 'Saldo Bersih';
  static const String totalIncomeUpper = 'TOTAL PEMASUKAN';
  static const String totalExpenseUpper = 'TOTAL PENGELUARAN';
  static const String balanceUpper = 'SALDO BERSIH';
  static const String descriptionHeader = 'KETERANGAN';
  static const String amountHeaderRp = 'NOMINAL (Rp)';
  static const String expenseCategoryHeader = 'KATEGORI PENGELUARAN';
  static const String percentageHeader = 'PERSENTASE';
  static const String totalRow = 'TOTAL';

  // === Nama sheet Excel ===
  static const String sheetTransactions = 'Transaksi';
  static const String sheetSummary = 'Ringkasan';

  // === Share sheet ===
  /// `"Laporan Keuangan FinTrack - Desember 2026"`
  static String sharePdfSubject(String period) =>
      'Laporan Keuangan FinTrack - $period';

  /// `"Laporan keuangan FinTrack periode Desember 2026."`
  static String sharePdfText(String period) =>
      'Laporan keuangan FinTrack periode $period.';

  static String shareExcelSubject(String period) =>
      'Laporan Keuangan FinTrack - $period';

  /// `"Data transaksi FinTrack periode Desember 2026."`
  static String shareExcelText(String period) =>
      'Data transaksi FinTrack periode $period.';

  // === Error ===
  static const String excelSaveFailed = 'Gagal menyimpan file Excel';

  // === Kalimat dinamis ===
  static String printedAt(String when) => 'Dicetak: $when';
  static String createdAt(String when) => 'Dibuat: $when';
  static String period(String value) => 'Periode: $value';
  static String transactionListHeader(int count) =>
      'Daftar Transaksi ($count transaksi)';
  static String pageOf(int page, int pages) => 'Halaman $page dari $pages';
}
