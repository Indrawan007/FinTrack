import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Palet warna, formatter, dan helper cell untuk dokumen PDF.
///
/// Warnanya sejalan dengan palet Excel (`excel/excel_sheet_style.dart`) supaya
/// hasil ekspor PDF dan `.xlsx` terlihat satu keluarga.
abstract class PdfReportStyle {
  // === Palet warna ===
  static final primary = PdfColor.fromHex('#2563EB');
  static final income = PdfColor.fromHex('#10B981');
  static final expense = PdfColor.fromHex('#EF4444');
  static final lightGray = PdfColor.fromHex('#F8FAFC');
  static final border = PdfColor.fromHex('#E2E8F0');
  static final textPrimary = PdfColor.fromHex('#1E293B');
  static final textSecondary = PdfColor.fromHex('#64748B');

  // === Formatter ===
  static final currencyFormat = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  static final dateFormat = DateFormat('dd/MM/yyyy');
  static final dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');

  /// Cell header tabel: teks putih tebal.
  static pw.Widget headerCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: PdfColors.white,
          fontSize: 10,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  /// Cell data tabel.
  static pw.Widget dataCell(
    String text, {
    PdfColor? textColor,
    bool bold = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: pw.Text(
        text,
        style: pw.TextStyle(
          color: textColor ?? textPrimary,
          fontSize: 9,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        ),
      ),
    );
  }
}
