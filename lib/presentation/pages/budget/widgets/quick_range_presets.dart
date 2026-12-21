// Chip preset rentang waktu cepat (minggu ini, bulan ini, dst).

import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:material_ui/material_ui.dart';

// ============================================================
// QuickRangePresets
// ============================================================

class QuickRangePresets extends StatelessWidget {
  final void Function(DateTime start, DateTime end) onSelect;

  const QuickRangePresets({super.key, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    final presets = [
      (
        AppStrings.thisWeek,
        now.subtract(Duration(days: now.weekday - 1)),
        now.add(Duration(days: 7 - now.weekday)),
      ),
      (
        AppStrings.thisMonth,
        DateTime(now.year, now.month, 1),
        DateTime(now.year, now.month + 1, 0),
      ),
      (
        AppStrings.threeMonths,
        now,
        DateTime(now.year, now.month + 3, now.day),
      ),
      (
        AppStrings.oneYear,
        now,
        DateTime(now.year + 1, now.month, now.day),
      ),
    ];

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: presets.map((preset) {
        final (label, start, end) = preset;
        return PresetChip(label: label, onTap: () => onSelect(start, end));
      }).toList(),
    );
  }
}

class PresetChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const PresetChip({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
