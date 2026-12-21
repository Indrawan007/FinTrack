import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/presentation/widgets/custom_text_field.dart';
import 'package:material_ui/material_ui.dart';

/// Pemilih tanggal transaksi (read-only field + `showDatePicker`).
class TransactionDatePicker extends StatelessWidget {
  final DateTime date;
  final ValueChanged<DateTime> onChanged;

  const TransactionDatePicker({
    super.key,
    required this.date,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      label: AppStrings.date,
      hint: DateFormatter.formatFull(date),
      readOnly: true,
      suffix: const Icon(Icons.calendar_today_rounded, size: 20),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: date,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
          locale: const Locale('id', 'ID'),
        );
        if (picked != null) {
          onChanged(picked);
        }
      },
    );
  }
}
