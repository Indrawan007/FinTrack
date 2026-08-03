/// Enum untuk jenis transaksi keuangan.
///
/// [income] - Pemasukan (uang masuk)
/// [expense] - Pengeluaran (uang keluar)
enum TransactionType {
  income('Pemasukan'),
  expense('Pengeluaran');

  final String label;
  const TransactionType(this.label);
}

/// Enum untuk rentang waktu filter/laporan.
enum DateRange {
  daily('Harian'),
  weekly('Mingguan'),
  monthly('Bulanan'),
  yearly('Tahunan');

  final String label;
  const DateRange(this.label);
}
