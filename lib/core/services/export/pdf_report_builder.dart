import 'dart:typed_data';

import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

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
    // Font diambil dari aset yang dibundel (bukan `PdfGoogleFonts`, yang
    // mengunduh dari jaringan) supaya ekspor PDF tetap jalan offline.
    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: await _pdfFont('assets/fonts/Inter_400Regular.ttf'),
        bold: await _pdfFont('assets/fonts/Inter_700Bold.ttf'),
        italic: await _pdfFont('assets/fonts/Inter_400Italic.ttf'),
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

  /// Muat font PDF dari aset aplikasi.
  Future<pw.Font> _pdfFont(String asset) async {
    return pw.Font.ttf(await rootBundle.load(asset));
  }
}
