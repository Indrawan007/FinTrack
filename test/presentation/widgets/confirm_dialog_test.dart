import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/presentation/widgets/confirm_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Dialog konfirmasi: label default & nilai kembalian.
void main() {
  Future<bool?> showDialogAndTap(
    WidgetTester tester, {
    required String tapLabel,
    void Function(bool? result)? onResult,
  }) async {
    bool? result;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () async {
                  result = await ConfirmDialog.show(
                    context,
                    title: 'Judul',
                    message: 'Pesan',
                  );
                  onResult?.call(result);
                },
                child: const Text('buka'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('buka'));
    await tester.pumpAndSettle();

    // Label default memakai konstanta, bukan literal di widget.
    expect(find.text(AppStrings.delete), findsOneWidget);
    expect(find.text(AppStrings.cancel), findsOneWidget);

    await tester.tap(find.text(tapLabel));
    await tester.pumpAndSettle();

    return result;
  }

  testWidgets('label default "Hapus" dan "Batal" dari AppStrings',
      (tester) async {
    final result = await showDialogAndTap(tester, tapLabel: AppStrings.delete);

    expect(result, isTrue);
    expect(find.byType(ConfirmDialog), findsNothing);
  });

  testWidgets('tombol batal mengembalikan false', (tester) async {
    final result = await showDialogAndTap(tester, tapLabel: AppStrings.cancel);

    expect(result, isFalse);
  });
}
