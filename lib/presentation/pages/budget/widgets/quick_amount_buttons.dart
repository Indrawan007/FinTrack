// Tombol nominal cepat (100rb, 500rb, 1jt, dst).

import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:material_ui/material_ui.dart';

// ============================================================
// QuickAmountButtons
// ============================================================

class QuickAmountButtons extends StatelessWidget {
  final void Function(int amount) onSelect;

  const QuickAmountButtons({super.key, required this.onSelect});

  static const _quickAmounts = [
    (100000, '100rb'),
    (500000, '500rb'),
    (1000000, '1jt'),
    (2000000, '2jt'),
    (5000000, '5jt'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.quickAmounts,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _quickAmounts.map((item) {
            final (amount, label) = item;
            return QuickAmountChip(
              label: label,
              onTap: () => onSelect(amount),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class QuickAmountChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const QuickAmountChip({super.key, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
