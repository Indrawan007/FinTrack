import 'dart:io';

import 'package:fintrack/core/constants/export_strings.dart';
import 'package:fintrack/domain/usecases/get_summary.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../domain/entities/transaction_entity.dart';
import 'export/excel_report_builder.dart';
import 'export/pdf_report_builder.dart';

/// Service untuk mengekspor data ke format PDF dan Excel.
///
/// Tanggung jawabnya sengaja sempit:
/// 1. minta dokumen jadi ke builder ([PdfReportBuilder] / [ExcelReportBuilder])
/// 2. tulis ke file sementara
/// 3. bagikan lewat share sheet sistem
///
/// Tata letak masing-masing format tinggal di file buildernya sendiri,
/// sehingga file ini tidak lagi menampung 700+ baris kode layout.
class ExportService {
  final PdfReportBuilder _pdfBuilder = PdfReportBuilder();
  final ExcelReportBuilder _excelBuilder = ExcelReportBuilder();

  /// Mengekspor laporan keuangan ke format PDF lalu membagikannya.
  ///
  /// [transactions] : Daftar transaksi yang diekspor
  /// [summary]      : Ringkasan keuangan (total & per kategori)
  /// [period]       : Label periode, e.g. "Januari 2024"
  Future<void> exportToPdf({
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
    required String period,
  }) async {
    final bytes = await _pdfBuilder.build(
      transactions: transactions,
      summary: summary,
      period: period,
    );

    final file = await _writeTempFile(
      bytes: bytes,
      period: period,
      extension: 'pdf',
    );

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: ExportStrings.sharePdfSubject(period),
      text: ExportStrings.sharePdfText(period),
    );
  }

  /// Mengekspor data transaksi ke format Excel (.xlsx) lalu membagikannya.
  ///
  /// [transactions] : Daftar transaksi
  /// [summary]      : Ringkasan keuangan
  /// [period]       : Label periode laporan
  Future<void> exportToExcel({
    required List<TransactionEntity> transactions,
    required FinancialSummary summary,
    required String period,
  }) async {
    final bytes = _excelBuilder.build(
      transactions: transactions,
      summary: summary,
      period: period,
    );

    final file = await _writeTempFile(
      bytes: bytes,
      period: period,
      extension: 'xlsx',
    );

    await Share.shareXFiles(
      [XFile(file.path)],
      subject: ExportStrings.shareExcelSubject(period),
      text: ExportStrings.shareExcelText(period),
    );
  }

  /// Menulis bytes ke folder sementara dengan nama file berperiode.
  ///
  /// Nama file memakai `_` sebagai pengganti spasi karena share sheet di
  /// beberapa platform memotong nama yang mengandung spasi.
  Future<File> _writeTempFile({
    required List<int> bytes,
    required String period,
    required String extension,
  }) async {
    final tempDir = await getTemporaryDirectory();
    final safePeriod = period.replaceAll(' ', '_');
    final file = File(
      '${tempDir.path}/FinTrack_Laporan_$safePeriod.$extension',
    );
    await file.writeAsBytes(bytes);
    return file;
  }
}
