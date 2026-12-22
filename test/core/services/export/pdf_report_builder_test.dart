import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/services/export/pdf_report_builder.dart';
import 'package:fintrack/domain/entities/transaction_entity.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:flutter_test/flutter_test.dart';

/// Test dokumen PDF hasil ekspor (`PdfReportBuilder`).
///
/// Font dimuat dari `assets/fonts/` (bukan jaringan), jadi kalau aset font
/// hilang atau rusak, test ini gagal — persis yang ingin dicegah.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  TransactionEntity transaction({
    required String id,
    required int amount,
    required TransactionType type,
    required String category,
    String note = '',
  }) {
    final when = DateTime(2026, 12, 20, 10, 30);
    return TransactionEntity(
      id: id,
      amount: amount,
      type: type,
      categoryId: category.toLowerCase(),
      categoryName: category,
      note: note,
      date: when,
      createdAt: when,
    );
  }

  const summary = FinancialSummary(
    totalIncome: 1500000,
    totalExpense: 600000,
    balance: 900000,
    expenseByCategory: {'Makanan': 500000, 'Transportasi': 100000},
  );

  test('menghasilkan dokumen PDF dari daftar transaksi', () async {
    final transactions = [
      transaction(
        id: 't1',
        amount: 1500000,
        type: TransactionType.income,
        category: 'Gaji',
        note: 'Gaji Desember',
      ),
      transaction(
        id: 't2',
        amount: 500000,
        type: TransactionType.expense,
        category: 'Makanan',
        note: 'Belanja mingguan',
      ),
    ];

    final bytes = await PdfReportBuilder().build(
      transactions: transactions,
      summary: summary,
      period: 'Desember 2026',
    );

    // Header file PDF selalu diawali `%PDF-`.
    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    // Dokumen berisi teks + tabel, jadi ukurannya tidak mungkin trivial.
    expect(bytes.length, greaterThan(5000));
    // Penanda akhir dokumen.
    expect(
      String.fromCharCodes(bytes.skip(bytes.length - 1024)),
      contains('%%EOF'),
    );
  });

  test('tetap membuat dokumen saat tidak ada transaksi', () async {
    final bytes = await PdfReportBuilder().build(
      transactions: const [],
      summary: const FinancialSummary(
        totalIncome: 0,
        totalExpense: 0,
        balance: 0,
        expenseByCategory: {},
      ),
      period: 'Desember 2026',
    );

    expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });
}
