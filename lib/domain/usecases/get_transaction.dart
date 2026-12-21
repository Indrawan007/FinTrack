import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';

import '../entities/transaction_page.dart';

/// Use case untuk mengambil daftar transaksi.
///
/// Menerapkan Single Responsibility Principle - class ini
/// hanya bertanggung jawab untuk satu operasi bisnis.
class GetTransactions {
  final TransactionRepository _repository;

  GetTransactions(this._repository);

  /// Menjalankan use case.
  ///
  /// Parameter opsional untuk filtering & pagination:
  /// - [startDate]: Tanggal awal filter
  /// - [endDate]: Tanggal akhir filter
  /// - [type]: Jenis transaksi (income/expense)
  /// - [limit]: Jumlah baris maksimum pada halaman ini
  /// - [offset]: Jumlah baris yang dilewati
  ///
  /// Total pemasukan/pengeluaran dihitung untuk **seluruh rentang**
  /// [startDate]-[endDate] (bukan hanya halaman ini), sehingga ringkasan
  /// tetap benar ketika daftar dipaginasi. Total hanya dihitung bila kedua
  /// tanggal diberikan; jika tidak, nilainya 0.
  Future<TransactionPage> call({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    int? limit,
    int? offset,
  }) async {
    // Ambil satu baris ekstra untuk mendeteksi apakah masih ada halaman
    // berikutnya tanpa query tambahan (COUNT).
    final fetchLimit = limit == null ? null : limit + 1;

    final fetched = await _repository.getTransactions(
      startDate: startDate,
      endDate: endDate,
      type: type,
      limit: fetchLimit,
      offset: offset,
    );

    // `sublist` hanya dipakai saat limit terpenuhi, sehingga limit pasti
    // tidak null di cabang tersebut.
    var transactions = fetched;
    var hasMore = false;

    if (limit != null && fetched.length > limit) {
      hasMore = true;
      transactions = fetched.sublist(0, limit);
    }

    var totalIncome = 0.0;
    var totalExpense = 0.0;

    if (startDate != null && endDate != null) {
      final totals = await Future.wait([
        _repository.getTotalIncome(startDate: startDate, endDate: endDate),
        _repository.getTotalExpense(startDate: startDate, endDate: endDate),
      ]);
      totalIncome = totals[0];
      totalExpense = totals[1];
    }

    return TransactionPage(
      transactions: transactions,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      hasMore: hasMore,
    );
  }
}
