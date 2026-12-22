import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:material_ui/material_ui.dart';

/// Widget card untuk menampilkan ringkasan saldo.
///
/// Menampilkan tiga informasi utama:
/// - Saldo (balance)
/// - Total pemasukan
/// - Total pengeluaran
class SummaryCard extends StatelessWidget {
  final int balance;
  final int totalIncome;
  final int totalExpense;

  const SummaryCard({
    super.key,
    required this.balance,
    required this.totalIncome,
    required this.totalExpense,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.primaryDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          // === Label Saldo ===
          Text(
            AppStrings.summaryBalanceThisMonth,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white70,
                ),
          ),
          const SizedBox(height: 4),

          // === Jumlah Saldo ===
          Text(
            CurrencyFormatter.format(balance),
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 20),

          // === Row Pemasukan & Pengeluaran ===
          Row(
            children: [
              // Pemasukan
              Expanded(
                child: _IncomeExpenseItem(
                  icon: Icons.arrow_downward_rounded,
                  label: AppStrings.income,
                  amount: totalIncome,
                  color: AppColors.income,
                ),
              ),
              // Divider
              Container(
                width: 1,
                height: 40,
                color: Colors.white24,
              ),
              // Pengeluaran
              Expanded(
                child: _IncomeExpenseItem(
                  icon: Icons.arrow_upward_rounded,
                  label: AppStrings.expense,
                  amount: totalExpense,
                  color: AppColors.expense,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Widget internal untuk menampilkan item pemasukan/pengeluaran.
class _IncomeExpenseItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final int amount;
  final Color color;

  const _IncomeExpenseItem({
    required this.icon,
    required this.label,
    required this.amount,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white24,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 16),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 11,
              ),
            ),
            Text(
              CurrencyFormatter.formatCompact(amount),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
