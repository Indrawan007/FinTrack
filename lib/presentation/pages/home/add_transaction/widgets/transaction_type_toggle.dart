import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:material_ui/material_ui.dart';

/// Toggle Pemasukan / Pengeluaran pada form transaksi.
///
/// Hanya menampilkan pilihan; perubahan tipe ditangani pemanggil lewat
/// [onChanged] (termasuk reset kategori dan reload daftar kategori).
class TransactionTypeToggle extends StatelessWidget {
  final TransactionType selected;
  final ValueChanged<TransactionType> onChanged;

  const TransactionTypeToggle({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.type,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 14,
              ),
        ),
        const SizedBox(height: 8),
        Row(
          children: TransactionType.values.map((type) {
            final isSelected = type == selected;
            final color = type == TransactionType.income
                ? AppColors.income
                : AppColors.expense;

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: type == TransactionType.income ? 6 : 0,
                  left: type == TransactionType.expense ? 6 : 0,
                ),
                child: InkWell(
                  onTap: () => onChanged(type),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected ? color.withValues(alpha: 0.1) : null,
                      border: Border.all(
                        color: isSelected ? color : AppColors.lightBorder,
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            type == TransactionType.income
                                ? Icons.arrow_downward_rounded
                                : Icons.arrow_upward_rounded,
                            color: isSelected
                                ? color
                                : Theme.of(context).iconTheme.color,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            type.label,
                            style: TextStyle(
                              color: isSelected
                                  ? color
                                  : Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.color,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
