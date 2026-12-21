import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';

import '../entities/transaction_entity.dart';

/// Use case untuk mengambil daftar transaksi.
///
/// Menerapkan Single Responsibility Principle - class ini
/// hanya bertanggung jawab untuk satu operasi bisnis.
class GetTransactions {
  final TransactionRepository _repository;

  GetTransactions(this._repository);

  /// Menjalankan use case.
  ///
  /// Parameter opsional untuk filtering:
  /// - [startDate]: Tanggal awal filter
  /// - [endDate]: Tanggal akhir filter
  /// - [type]: Jenis transaksi (income/expense)
  Future<List<TransactionEntity>> call({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
  }) {
    return _repository.getTransactions(
      startDate: startDate,
      endDate: endDate,
      type: type,
    );
  }
}
