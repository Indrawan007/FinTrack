import 'dart:typed_data';

import 'package:excel/excel.dart';
import 'package:fintrack/core/constants/export_strings.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';

import '../../../domain/entities/transaction_entity.dart';
import 'excel/excel_summary_sheet.dart';
import 'excel/excel_transaction_sheet.dart';

/// Pembangun workbook Excel (.xlsx) laporan keuangan.
///
/// Dua sheet:
/// - **Transaksi** : seluruh transaksi + baris total (`ExcelTransactionSheet`)
/// - **Ringkasan** : total utama & agregasi pengeluaran per kategori
///   (`ExcelSummarySheet`)
class ExcelReportBuilder {
  /// Membangun workbook dan mengembalikan byte-nya.
  Uint8List build({
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
    required String period,
  }) {
    final excel = Excel.createExcel();

    // Sheet default bawaan paket dihapus supaya file hanya berisi sheet kita.
    excel.delete('Sheet1');

    ExcelTransactionSheet.build(
      excel: excel,
      transactions: transactions,
      summary: summary,
    );
    ExcelSummarySheet.build(
      excel: excel,
      summary: summary,
      period: period,
    );

    final bytes = excel.save();
    if (bytes == null) {
      throw Exception(ExportStrings.excelSaveFailed);
    }

    return Uint8List.fromList(bytes);
  }
}
