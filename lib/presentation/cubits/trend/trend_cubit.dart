import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/domain/usecases/get_trend.dart';
import 'package:fintrack/presentation/cubits/trend/trend_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Cubit untuk mengelola state data trend keuangan.
///
/// Menyediakan data untuk:
/// - Line chart trend income vs expense
/// - Filter berdasarkan DateRange (weekly/monthly/yearly)
class TrendCubit extends Cubit<TrendState> {
  final GetTrend _getTrend;

  TrendCubit({required GetTrend getTrend})
      : _getTrend = getTrend,
        super(const TrendInitial());

  /// Memuat data trend untuk [dateRange] yang dipilih.
  Future<void> loadTrend(DateRange dateRange) async {
    emit(const TrendLoading());

    try {
      final points = await _getTrend(dateRange);
      emit(TrendLoaded(points: points, selectedRange: dateRange));
    } catch (e) {
      emit(TrendError('Gagal memuat data trend: ${e.toString()}'));
    }
  }
}
