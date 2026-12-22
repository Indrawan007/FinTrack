import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/domain/repositories/transaction_repository.dart';

import '../entities/transaction_entity.dart';

/// Use case untuk memperbarui transaksi yang sudah ada.
///
/// Aturan validasinya sengaja sama dengan usecase tambah transaksi supaya data yang
/// sudah tersimpan tidak bisa "diperbaiki" menjadi tidak valid (mis. nominal
/// nol) lewat halaman edit.
class UpdateTransaction {
  final TransactionRepository _repository;

  UpdateTransaction(this._repository);

  /// Menjalankan use case.
  ///
  /// Throws [ArgumentError] jika validasi gagal.
  Future<void> call(TransactionEntity transaction) {
    if (transaction.id.isEmpty) {
      throw ArgumentError(ErrorStrings.invalidTransactionId);
    }
    if (transaction.amount <= 0) {
      throw ArgumentError(ErrorStrings.transactionAmountMustBePositive);
    }
    if (transaction.categoryId.isEmpty) {
      throw ArgumentError(ErrorStrings.categoryRequired);
    }

    return _repository.updateTransaction(transaction);
  }
}
