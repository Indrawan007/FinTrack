import 'dart:async';

import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:fintrack/core/utils/extensions.dart';
import 'package:fintrack/domain/usecases/add_transaction.dart';
import 'package:fintrack/domain/usecases/delete_transaction.dart';
import 'package:fintrack/domain/usecases/update_transaction.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/transaction_entity.dart';
import '../../../domain/usecases/get_transaction.dart';

/// Cubit yang mengelola state transaksi keuangan.
///
/// Cubit ini di-register sebagai **factory** (satu instance per halaman,
/// ditutup lewat `dispose()` halaman). Sinkronisasi antar halaman
/// dilakukan lewat [DataChangeNotifier]: setiap perubahan data di-broadcast,
/// lalu semua cubit yang masih hidup memuat ulang datanya sendiri.
///
/// Daftar transaksi dimuat **per halaman** ([defaultPageSize] baris) dan
/// halaman berikutnya diambil lewat [loadMore], sehingga halaman Riwayat
/// tidak menarik seluruh riwayat sekaligus.
class TransactionCubit extends Cubit<TransactionState> {
  final GetTransactions _getTransactions;
  final AddTransaction _addTransaction;
  final UpdateTransaction _updateTransaction;
  final DeleteTransaction _deleteTransaction;

  /// Jumlah baris default per halaman.
  static const int defaultPageSize = 20;

  StreamSubscription<DataChangeType>? _dataChangeSubscription;

  // Filter terakhir untuk reload & halaman berikutnya
  DateTime? _lastStartDate;
  DateTime? _lastEndDate;
  TransactionType? _lastType;

  int _pageSize = defaultPageSize;
  int _offset = 0;

  /// Dinaikkan setiap pemuatan halaman pertama. Hasil `loadMore` yang
  /// selesai setelah reload (nomor generasi berubah) dibuang, supaya data
  /// basi tidak menimpa hasil yang lebih baru.
  int _loadGeneration = 0;

  TransactionCubit({
    required GetTransactions getTransactions,
    required AddTransaction addTransaction,
    required UpdateTransaction updateTransaction,
    required DeleteTransaction deleteTransaction,
  })  : _getTransactions = getTransactions,
        _addTransaction = addTransaction,
        _updateTransaction = updateTransaction,
        _deleteTransaction = deleteTransaction,
        super(const TransactionInitial()) {
    // Dengarkan perubahan dari halaman lain (mis. tambah transaksi).
    _dataChangeSubscription = DataChangeNotifier().stream.listen(_onDataChange);
  }

  void _onDataChange(DataChangeType type) {
    final isTransactionChange = type == DataChangeType.transactionAdded ||
        type == DataChangeType.transactionDeleted ||
        type == DataChangeType.transactionUpdated;

    if (isTransactionChange && !isClosed) {
      reload();
    }
  }

  /// Memuat halaman pertama transaksi (bulan ini atau range custom).
  ///
  /// [keepCurrentData] dipakai saat memuat ulang karena data berubah: daftar
  /// yang sudah tampil dibiarkan di layar (tanpa `TransactionLoading`)
  /// sehingga halaman tidak berkedip menjadi spinner penuh.
  Future<void> loadTransactions({
    DateTime? startDate,
    DateTime? endDate,
    TransactionType? type,
    int pageSize = defaultPageSize,
    bool keepCurrentData = false,
  }) async {
    if (isClosed) return;

    // Hanya pertahankan data bila memang sudah ada yang tampil; pemuatan
    // pertama tetap menampilkan spinner.
    final keepData = keepCurrentData && state is TransactionLoaded;
    if (!keepData) emit(const TransactionLoading());
    _loadGeneration++;

    try {
      final now = DateTime.now();
      final start = startDate ?? now.startOfMonth;
      final end = endDate ?? now.endOfMonth;

      // Simpan filter untuk reload & pagination
      _lastStartDate = start;
      _lastEndDate = end;
      _lastType = type;
      _pageSize = pageSize;

      final page = await _getTransactions(
        startDate: start,
        endDate: end,
        type: type,
        limit: pageSize,
        offset: 0,
      );

      // Cubit bisa saja sudah ditutup (halaman ditutup) saat query selesai.
      if (isClosed) return;

      _offset = page.transactions.length;

      emit(TransactionLoaded(
        transactions: page.transactions,
        totalIncome: page.totalIncome,
        totalExpense: page.totalExpense,
        hasMore: page.hasMore,
      ));
    } catch (e, stackTrace) {
      AppLogger.error(
        ErrorStrings.loadTransaction,
        error: e,
        stackTrace: stackTrace,
        name: 'TransactionCubit',
      );

      if (isClosed) return;
      emit(const TransactionError(ErrorStrings.loadTransaction));
    }
  }

  /// Memuat halaman berikutnya dan menambahkannya ke daftar.
  ///
  /// Aman dipanggil berulang (mis. dari scroll listener): permintaan
  /// diabaikan bila tidak ada halaman lagi atau masih memuat.
  Future<void> loadMore() async {
    if (isClosed) return;

    final current = state;
    if (current is! TransactionLoaded) return;
    if (!current.hasMore || current.isLoadingMore) return;

    final generation = _loadGeneration;
    emit(current.copyWith(isLoadingMore: true));

    try {
      final page = await _getTransactions(
        startDate: _lastStartDate,
        endDate: _lastEndDate,
        type: _lastType,
        limit: _pageSize,
        offset: _offset,
      );

      // Reload bisa saja terjadi selagi query berjalan: hasil lama dibuang
      // agar daftar tidak tercampur dan `_offset` tidak dobel.
      if (isClosed || generation != _loadGeneration) return;

      final latest = state;
      if (latest is! TransactionLoaded) return;

      _offset += page.transactions.length;

      emit(latest.copyWith(
        transactions: [...latest.transactions, ...page.transactions],
        totalIncome: page.totalIncome,
        totalExpense: page.totalExpense,
        hasMore: page.hasMore,
        isLoadingMore: false,
      ));
    } catch (e, stackTrace) {
      AppLogger.error(
        ErrorStrings.loadMoreTransaction,
        error: e,
        stackTrace: stackTrace,
        name: 'TransactionCubit',
      );

      // Jangan hapus data yang sudah tampil — cukup matikan indikator.
      if (isClosed || generation != _loadGeneration) return;
      final latest = state;
      if (latest is TransactionLoaded) {
        emit(latest.copyWith(isLoadingMore: false));
      }
    }
  }

  /// Reload halaman pertama dengan filter terakhir.
  ///
  /// Data yang sudah tampil tetap di layar selama query berjalan.
  Future<void> reload() async {
    await loadTransactions(
      startDate: _lastStartDate,
      endDate: _lastEndDate,
      type: _lastType,
      pageSize: _pageSize,
      keepCurrentData: true,
    );
  }

  /// Menambahkan transaksi baru.
  ///
  /// Setelah berhasil, event di-broadcast via [DataChangeNotifier]
  /// sehingga cubit di halaman lain (Beranda, Riwayat, Ringkasan,
  /// Anggaran) ikut memuat ulang datanya.
  ///
  /// Mengembalikan `true` jika transaksi benar-benar tersimpan, sehingga
  /// UI bisa menampilkan pesan sukses/gagal yang akurat.
  Future<bool> addNewTransaction(TransactionEntity transaction) async {
    try {
      await _addTransaction(transaction);
      DataChangeNotifier().notify(DataChangeType.transactionAdded);
      return true;
    } catch (e, stackTrace) {
      AppLogger.error(
        ErrorStrings.saveTransaction,
        error: e,
        stackTrace: stackTrace,
        name: 'TransactionCubit',
      );

      if (!isClosed) {
        emit(const TransactionError(ErrorStrings.addTransaction));
      }
      return false;
    }
  }

  /// Menyimpan perubahan transaksi yang sudah ada.
  ///
  /// Sama seperti [addNewTransaction], keberhasilan di-broadcast lewat
  /// [DataChangeNotifier] (`transactionUpdated`) sehingga Beranda, Riwayat,
  /// Ringkasan, dan Anggaran ikut memuat ulang.
  ///
  /// Mengembalikan `false` bila penyimpanan gagal.
  Future<bool> editTransaction(TransactionEntity transaction) async {
    try {
      await _updateTransaction(transaction);
      DataChangeNotifier().notify(DataChangeType.transactionUpdated);
      return true;
    } catch (e, stackTrace) {
      AppLogger.error(
        ErrorStrings.updateTransaction,
        error: e,
        stackTrace: stackTrace,
        name: 'TransactionCubit',
      );

      if (!isClosed) {
        emit(const TransactionError(ErrorStrings.updateTransaction));
      }
      return false;
    }
  }

  /// Menghapus transaksi lalu broadcast perubahan.
  Future<void> removeTransaction(String id) async {
    try {
      await _deleteTransaction(id);
      DataChangeNotifier().notify(DataChangeType.transactionDeleted);
    } catch (e, stackTrace) {
      AppLogger.error(
        ErrorStrings.deleteTransaction,
        error: e,
        stackTrace: stackTrace,
        name: 'TransactionCubit',
      );

      if (!isClosed) {
        emit(const TransactionError(ErrorStrings.deleteTransaction));
      }
    }
  }

  @override
  Future<void> close() async {
    await _dataChangeSubscription?.cancel();
    return super.close();
  }
}
