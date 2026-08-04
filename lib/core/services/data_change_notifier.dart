import 'dart:async';

/// Enum jenis perubahan data yang bisa di-broadcast.
enum DataChangeType {
  transactionAdded,
  transactionDeleted,
  transactionUpdated,
  budgetChanged,
  categoryChanged,
}

/// Service untuk broadcast perubahan data ke seluruh app.
///
/// Digunakan untuk memberitahu Cubit lain bahwa ada perubahan
/// sehingga mereka bisa auto-refresh.
///
/// Contoh penggunaan:
/// ```dart
/// // Broadcast event
/// DataChangeNotifier().notify(DataChangeType.transactionAdded);
///
/// // Listen event
/// DataChangeNotifier().stream.listen((event) {
///   if (event == DataChangeType.transactionAdded) {
///     loadData();
///   }
/// });
/// ```
class DataChangeNotifier {
  // ── Singleton ─────────────────────────────────────────────
  static final DataChangeNotifier _instance = DataChangeNotifier._internal();
  factory DataChangeNotifier() => _instance;
  DataChangeNotifier._internal();

  // ── Broadcast Stream ──────────────────────────────────────
  final _controller = StreamController<DataChangeType>.broadcast();

  /// Stream perubahan data yang bisa di-listen dari cubit manapun.
  Stream<DataChangeType> get stream => _controller.stream;

  /// Broadcast perubahan data.
  void notify(DataChangeType type) {
    if (!_controller.isClosed) {
      _controller.add(type);
    }
  }

  /// Tutup stream (jika app di-terminate).
  void dispose() {
    _controller.close();
  }
}
