import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:material_ui/material_ui.dart';

/// Dialog pemilih bulan untuk ekspor laporan.
///
/// Sebelumnya ekspor selalu memakai bulan berjalan tanpa memberi tahu user
/// (audit E9), sehingga transaksi bulan lain tidak bisa diekspor sama sekali.
///
/// `show` mengembalikan tanggal 1 pada bulan yang dipilih, atau `null` bila
/// user membatalkan.
class ExportPeriodDialog extends StatefulWidget {
  const ExportPeriodDialog({
    super.key,
    required this.months,
    required this.initialMonth,
  });

  /// Pilihan bulan, terbaru lebih dulu.
  final List<DateTime> months;
  final DateTime initialMonth;

  /// Batas jumlah bulan yang ditawarkan (dua tahun terakhir).
  static const int monthCount = 24;

  static Future<DateTime?> show(BuildContext context) {
    final now = DateTime.now();
    final months = List<DateTime>.generate(
      monthCount,
      (index) => DateTime(now.year, now.month - index, 1),
    );

    return showDialog<DateTime>(
      context: context,
      builder: (dialogContext) => ExportPeriodDialog(
        months: months,
        initialMonth: months.first,
      ),
    );
  }

  @override
  State<ExportPeriodDialog> createState() => _ExportPeriodDialogState();
}

class _ExportPeriodDialogState extends State<ExportPeriodDialog> {
  late DateTime _selected = widget.initialMonth;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text(AppStrings.exportPeriodTitle),
      content: DropdownButton<DateTime>(
        value: _selected,
        isExpanded: true,
        items: [
          for (final month in widget.months)
            DropdownMenuItem<DateTime>(
              value: month,
              child: Text(DateFormatter.formatMonthYear(month)),
            ),
        ],
        onChanged: (value) {
          if (value == null) return;
          setState(() => _selected = value);
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text(AppStrings.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_selected),
          child: const Text(AppStrings.export),
        ),
      ],
    );
  }
}
