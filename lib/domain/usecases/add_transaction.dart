import 'package:fintrack/domain/repositories/transaction_repository.dart';

import '../entities/transaction_entity.dart';

/// Use case untuk menambahkan transaksi baru.
class AddTransaction {
  final TransactionRepository _repository;

  AddTransaction(this._repository);

  /// Menjalankan use case.
  ///
  /// Melakukan validasi bisnis sebelum menyimpan:
  /// - Amount harus lebih dari 0
  /// - Category harus terisi
  ///
  /// Throws [ArgumentError] jika validasi gagal.
  Future<void> call(TransactionEntity transaction) {
    // === Business Validation ===
    if (transaction.amount <= 0) {
      throw ArgumentError('Jumlah transaksi harus lebih dari 0');
    }
    if (transaction.categoryId.isEmpty) {
      throw ArgumentError('Kategori harus dipilih');
    }

    return _repository.addTransaction(transaction);
  }
}
