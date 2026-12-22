import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';

/// Use case untuk menghapus transaksi.
class DeleteTransaction {
  final TransactionRepository _repository;

  DeleteTransaction(this._repository);

  /// Menghapus transaksi berdasarkan [id].
  ///
  /// Throws [ArgumentError] jika id kosong.
  Future<void> call(String id) {
    if (id.isEmpty) {
      throw ArgumentError(ErrorStrings.invalidTransactionId);
    }
    return _repository.deleteTransaction(id);
  }
}
