/// Filter rentang waktu (Weekly / Monthly / Yearly) untuk halaman Analytics.

library;

import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:material_ui/material_ui.dart';

// ============================================================
// DATE RANGE FILTER
// ============================================================

class DateRangeFilter extends StatelessWidget {
  final DateRange selected;
  final void Function(DateRange) onChanged;

  const DateRangeFilter({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          DateRange.weekly,
          DateRange.monthly,
          DateRange.yearly,
        ].map((range) {
          final isSelected = range == selected;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ChoiceChip(
              label: Text(range.label),
              selected: isSelected,
              selectedColor: AppColors.primary,
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : null,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                fontSize: 13,
              ),
              onSelected: (_) => onChanged(range),
            ),
          );
        }).toList(),
      ),
    );
  }
}
