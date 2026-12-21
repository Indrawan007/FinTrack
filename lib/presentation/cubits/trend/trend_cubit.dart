import 'dart:async';

import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/error_strings.dart';
import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:fintrack/core/utils/app_logger.dart';
import 'package:fintrack/domain/usecases/get_trend.dart';
import 'package:fintrack/presentation/cubits/trend/trend_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TrendCubit extends Cubit<TrendState> {
  final GetTrend _getTrend;

  StreamSubscription<DataChangeType>? _dataChangeSubscription;
  DateRange _lastRange = DateRange.monthly;

  TrendCubit({required GetTrend getTrend})
      : _getTrend = getTrend,
        super(const TrendInitial()) {
    _dataChangeSubscription = DataChangeNotifier().stream.listen(_onDataChange);
  }

  void _onDataChange(DataChangeType type) {
    if (isClosed) return;
    if (type == DataChangeType.transactionAdded ||
        type == DataChangeType.transactionDeleted ||
        type == DataChangeType.transactionUpdated) {
      loadTrend(_lastRange);
    }
  }

  Future<void> loadTrend(DateRange dateRange) async {
    if (isClosed) return;
    emit(const TrendLoading());
    _lastRange = dateRange;

    try {
      final points = await _getTrend(dateRange);
      if (isClosed) return;
      emit(TrendLoaded(points: points, selectedRange: dateRange));
    } catch (e, stackTrace) {
      AppLogger.error(
        ErrorStrings.loadTrend,
        error: e,
        stackTrace: stackTrace,
        name: 'TrendCubit',
      );
      if (isClosed) return;
      emit(TrendError(ErrorStrings.withDetail(ErrorStrings.loadTrend, e)));
    }
  }

  @override
  Future<void> close() {
    _dataChangeSubscription?.cancel();
    return super.close();
  }
}
