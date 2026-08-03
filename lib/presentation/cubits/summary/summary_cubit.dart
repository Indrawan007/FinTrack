import 'package:fintrack/core/utils/extensions.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:fintrack/presentation/cubits/summary/summary_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Cubit untuk mengelola state ringkasan/laporan keuangan.
class SummaryCubit extends Cubit<SummaryState> {
  final GetSummary _getSummary;

  SummaryCubit({required GetSummary getSummary})
      : _getSummary = getSummary,
        super(const SummaryInitial());

  /// Memuat ringkasan keuangan untuk periode tertentu.
  ///
  /// Default: bulan ini.
  Future<void> loadSummary({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    emit(const SummaryLoading());

    try {
      final now = DateTime.now();
      final start = startDate ?? now.startOfMonth;
      final end = endDate ?? now.endOfMonth;

      final summary = await _getSummary(startDate: start, endDate: end);
      emit(SummaryLoaded(summary));
    } catch (e) {
      emit(SummaryError('Gagal memuat ringkasan: ${e.toString()}'));
    }
  }
}
