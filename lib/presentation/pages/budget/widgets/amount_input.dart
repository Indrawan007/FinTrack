// Input nominal anggaran dengan pemisah ribuan otomatis.

import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_limits.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/thousands_separator_formatter.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

// ============================================================
// AmountInput
// ============================================================

class AmountInput extends StatelessWidget {
  final TextEditingController controller;

  const AmountInput({super.key, required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        // Batasi digit sebelum pemisah ribuan ditambahkan.
        LengthLimitingTextInputFormatter(AppLimits.maxAmountDigits),
        const ThousandsSeparatorFormatter(),
      ],
      style: theme.textTheme.headlineMedium?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      ),
      decoration: InputDecoration(
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 16, right: 8),
          child: Text(
            'Rp',
            style: theme.textTheme.titleLarge?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0),
        hintText: '0',
        hintStyle: theme.textTheme.headlineMedium?.copyWith(
          fontSize: 22,
          color: theme.hintColor.withValues(alpha: 0.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return AppStrings.enterAmount;
        final cleaned = value.replaceAll('.', '');
        final parsed = double.tryParse(cleaned);
        if (parsed == null || parsed <= 0) {
          return AppStrings.amountMustBePositive;
        }
        if (parsed > AppLimits.maxAmount) {
          return AppStrings.amountTooLarge;
        }
        return null;
      },
    );
  }
}
