import 'package:fintrack/core/constants/app_limits.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/core/utils/thousands_separator_formatter.dart';
import 'package:fintrack/presentation/widgets/custom_text_field.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Input nominal transaksi dengan pemisah ribuan otomatis.
class TransactionAmountField extends StatelessWidget {
  final TextEditingController controller;

  const TransactionAmountField({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return CustomTextField(
      controller: controller,
      label: AppStrings.amount,
      hint: '0',
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        // Batasi digit sebelum pemisah ribuan ditambahkan.
        LengthLimitingTextInputFormatter(AppLimits.maxAmountDigits),
        const ThousandsSeparatorFormatter(),
      ],
      prefix: const Padding(
        padding: EdgeInsets.only(left: 12),
        child: Text(
          'Rp',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) {
          return AppStrings.requiredField;
        }
        final amount = CurrencyFormatter.parse(value);
        if (amount <= 0) {
          return AppStrings.amountMustBePositive;
        }
        if (amount > AppLimits.maxAmount) {
          return AppStrings.amountTooLarge;
        }
        return null;
      },
    );
  }
}
