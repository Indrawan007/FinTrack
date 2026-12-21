import 'package:fintrack/core/constants/export_strings.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Footer halaman: keterangan aplikasi + nomor halaman.
abstract class PdfFooterSection {
  static pw.Widget build(pw.Context context) {
    return pw.Container(
      padding: const pw.EdgeInsets.symmetric(vertical: 10),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            ExportStrings.footer,
            style: const pw.TextStyle(color: PdfColors.grey, fontSize: 9),
          ),
          pw.Text(
            ExportStrings.pageOf(context.pageNumber, context.pagesCount),
            style: const pw.TextStyle(color: PdfColors.grey, fontSize: 9),
          ),
        ],
      ),
    );
  }
}
