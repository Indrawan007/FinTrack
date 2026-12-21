import 'dart:typed_data';

import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../../../domain/entities/transaction_entity.dart';
import 'pdf/pdf_footer_section.dart';
import 'pdf/pdf_header_section.dart';
import 'pdf/pdf_summary_section.dart';
import 'pdf/pdf_transaction_table.dart';

/// Pembangun dokumen PDF laporan keuangan.
///
/// Dipisah dari `ExportService` supaya file service tetap ramping: service
/// mengurus berbagi file, sedangkan file ini fokus pada urutan bagian dokumen.
/// Setiap bagian (header, kartu ringkasan, tabel, footer) punya file sendiri
/// di `export/pdf/`, dan palet/formatnya ada di `pdf/pdf_report_style.dart`.
class PdfReportBuilder {
  /// Membangun laporan PDF dan mengembalikan byte-nya.
  ///
  /// [transactions] : daftar transaksi yang dicetak
  /// [summary]      : ringkasan (total & per kategori) untuk kartu atas
  /// [period]       : label periode, mis. `"Januari 2024"`
  Future<Uint8List> build({
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
    required String period,
  }) async {
    // Font Inter disiapkan di sini agar dokumen bisa dirender offline
    // setelah bytes-nya jadi.
    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: await PdfGoogleFonts.interRegular(),
        bold: await PdfGoogleFonts.interBold(),
        italic: await PdfGoogleFonts.interItalic(),
      ),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        footer: PdfFooterSection.build,
        build: (context) => [
          PdfHeaderSection.build(period),
          pw.SizedBox(height: 24),
          PdfSummarySection.build(summary),
          pw.SizedBox(height: 24),
          PdfTransactionTable.build(transactions),
        ],
      ),
    );

    return pdf.save();
  }
}
