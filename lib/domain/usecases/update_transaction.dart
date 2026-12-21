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
      throw ArgumentError('ID transaksi tidak valid');
    }
    if (transaction.amount <= 0) {
      throw ArgumentError('Jumlah transaksi harus lebih dari 0');
    }
    if (transaction.categoryId.isEmpty) {
      throw ArgumentError('Kategori harus dipilih');
    }

    return _repository.updateTransaction(transaction);
  }
}
