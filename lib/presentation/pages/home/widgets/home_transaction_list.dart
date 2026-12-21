import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:fintrack/presentation/widgets/confirm_dialog.dart';
import 'package:fintrack/presentation/widgets/transaction_card.dart';
import 'package:material_ui/material_ui.dart';

import '../add_transaction/add_transaction_page.dart';
import 'empty_transaction_placeholder.dart';
import 'error_placeholder.dart';
import 'see_all_transactions_card.dart';

/// Daftar transaksi terbaru di Beranda (maksimal [maxTransactions] baris).
///
/// Menangani state loading/error/kosong, aksi hapus, dan membuka editor
/// transaksi saat kartu diketuk.
class HomeTransactionList extends StatelessWidget {
  final TransactionCubit transactionCubit;
  final TransactionState state;
  final int maxTransactions;
  final VoidCallback onSeeAllTap;

  const HomeTransactionList({
    super.key,
    required this.transactionCubit,
    required this.state,
    required this.maxTransactions,
    required this.onSeeAllTap,
  });

  @override
  Widget build(BuildContext context) {
    // ═══ INITIAL / LOADING ═══
    if (state is TransactionInitial || state is TransactionLoading) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: const CircularProgressIndicator(),
      );
    }

    // ═══ ERROR ═══
    if (state is TransactionError) {
      return ErrorPlaceholder(
        message: (state as TransactionError).message,
        onRetry: () => transactionCubit.loadTransactions(),
      );
    }

    // ═══ LOADED ═══
    if (state is TransactionLoaded) {
      final loaded = state as TransactionLoaded;

      // Kosong
      if (loaded.transactions.isEmpty) {
        return const EmptyTransactionPlaceholder();
      }

      // Ambil hanya [maxTransactions] transaksi terbaru
      final recentTransactions =
          loaded.transactions.take(maxTransactions).toList();

      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          children: [
            // Daftar transaksi
            for (int i = 0; i < recentTransactions.length; i++) ...[
              TransactionCard(
                transaction: recentTransactions[i],
                onTap: () => openTransactionEditor(
                  context,
                  initial: recentTransactions[i],
                ),
                onDelete: () => _confirmDelete(
                  context,
                  recentTransactions[i].id,
                ),
              ),
              if (i < recentTransactions.length - 1) const SizedBox(height: 8),
            ],

            // Card "Lihat Semua" jika ada transaksi lebih
            if (loaded.transactions.length > maxTransactions) ...[
              const SizedBox(height: 12),
              SeeAllTransactionsCard(
                remainingCount: loaded.transactions.length - maxTransactions,
                onTap: onSeeAllTap,
              ),
            ],
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  /// Konfirmasi lalu hapus transaksi lewat cubit.
  Future<void> _confirmDelete(
    BuildContext context,
    String transactionId,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: AppStrings.deleteTransaction,
      message: AppStrings.confirmDelete,
    );

    if (confirmed && context.mounted) {
      transactionCubit.removeTransaction(transactionId);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: const Text(AppStrings.transactionDeleted),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.income,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }
}
