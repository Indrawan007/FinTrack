import 'dart:async';

import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:fintrack/core/utils/extensions.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:fintrack/presentation/cubits/summary/summary_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Cubit untuk mengelola state ringkasan keuangan.
///
/// Auto-refresh saat ada perubahan transaksi via [DataChangeNotifier].
class SummaryCubit extends Cubit<SummaryState> {
  final GetSummary _getSummary;

  // Subscription untuk listen data change
  StreamSubscription<DataChangeType>? _dataChangeSubscription;

  // Filter terakhir
  DateTime? _lastStartDate;
  DateTime? _lastEndDate;

  SummaryCubit({required GetSummary getSummary})
      : _getSummary = getSummary,
        super(const SummaryInitial()) {
    // ✅ Listen perubahan data
    _dataChangeSubscription = DataChangeNotifier().stream.listen(_onDataChange);
  }

  /// Handler saat ada broadcast perubahan data.
  void _onDataChange(DataChangeType type) {
    if (isClosed) return;
    // Reload jika perubahan terkait transaksi/budget
    if (type == DataChangeType.transactionAdded ||
        type == DataChangeType.transactionDeleted ||
        type == DataChangeType.transactionUpdated) {
      reload();
    }
  }

  /// Memuat ringkasan keuangan.
  Future<void> loadSummary({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    if (isClosed) return;
    emit(const SummaryLoading());

    try {
      final now = DateTime.now();
      final start = startDate ?? now.startOfMonth;
      final end = endDate ?? now.endOfMonth;

      _lastStartDate = start;
      _lastEndDate = end;

      final summary = await _getSummary(startDate: start, endDate: end);
      if (isClosed) return;
      emit(SummaryLoaded(summary));
    } catch (e, stackTrace) {
      AppLogger.error(
        ErrorStrings.loadSummary,
        error: e,
        stackTrace: stackTrace,
        name: 'SummaryCubit',
      );
      if (isClosed) return;
      emit(SummaryError(ErrorStrings.withDetail(ErrorStrings.loadSummary, e)));
    }
  }

  /// Reload dengan filter terakhir.
  Future<void> reload() async {
    await loadSummary(
      startDate: _lastStartDate,
      endDate: _lastEndDate,
    );
  }

  @override
  Future<void> close() {
    _dataChangeSubscription?.cancel();
    return super.close();
  }
}
