import 'package:fintrack/core/services/data_change_notifier.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final notifier = DataChangeNotifier();

  test('event dikirim ke semua listener (broadcast)', () async {
    final first = <DataChangeType>[];
    final second = <DataChangeType>[];

    final sub1 = notifier.stream.listen(first.add);
    final sub2 = notifier.stream.listen(second.add);

    notifier.notify(DataChangeType.transactionAdded);
    await Future<void>.delayed(Duration.zero);

    expect(first, [DataChangeType.transactionAdded]);
    expect(second, [DataChangeType.transactionAdded]);

    await sub1.cancel();
    await sub2.cancel();
  });

  test('urutan event dipertahankan', () async {
    final events = <DataChangeType>[];
    final sub = notifier.stream.listen(events.add);

    notifier.notify(DataChangeType.budgetChanged);
    notifier.notify(DataChangeType.categoryChanged);
    await Future<void>.delayed(Duration.zero);

    expect(events, [
      DataChangeType.budgetChanged,
      DataChangeType.categoryChanged,
    ]);

    await sub.cancel();
  });

  test('notify setelah dispose tidak melempar error', () async {
    // Dispose diuji terakhir karena sifatnya permanen untuk singleton
    // di isolate test ini.
    notifier.dispose();

    expect(() => notifier.notify(DataChangeType.transactionDeleted),
        returnsNormally);
  });
}
