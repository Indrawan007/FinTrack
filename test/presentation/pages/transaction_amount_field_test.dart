import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/presentation/pages/home/add_transaction/widgets/transaction_amount_field.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Input nominal transaksi: batas digit & validasi nilai maksimum.
void main() {
  testWidgets('input dibatasi 12 digit (Rp 999.999.999.999)', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TransactionAmountField(controller: controller),
        ),
      ),
    );

    // 15 digit: formatter memotong ke 12 digit sebelum pemisah ribuan.
    await tester.enterText(find.byType(TextFormField), '123456789012345');
    await tester.pump();

    expect(controller.text, '123.456.789.012');
  });

  testWidgets('nilai di atas batas ditolak validator', (tester) async {
    // Data lama/programatik bisa melewati batas formatter, jadi validator
    // tetap harus menolaknya.
    final controller = TextEditingController(text: '9.999.999.999.999');
    addTearDown(controller.dispose);
    final formKey = GlobalKey<FormState>();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: formKey,
            child: TransactionAmountField(controller: controller),
          ),
        ),
      ),
    );

    expect(formKey.currentState!.validate(), isFalse);
    await tester.pump();

    expect(find.text(AppStrings.amountTooLarge), findsOneWidget);
  });

  testWidgets('nominal dalam batas lolos validasi', (tester) async {
    final controller = TextEditingController(text: '999.999.999.999');
    addTearDown(controller.dispose);
    final formKey = GlobalKey<FormState>();

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Form(
            key: formKey,
            child: TransactionAmountField(controller: controller),
          ),
        ),
      ),
    );

    expect(formKey.currentState!.validate(), isTrue);
  });
}
