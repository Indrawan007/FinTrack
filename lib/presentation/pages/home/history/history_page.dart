import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:fintrack/presentation/widgets/confirm_dialog.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:fintrack/presentation/widgets/transaction_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../domain/entities/transaction_entity.dart';

/// Halaman riwayat semua transaksi.
///
/// Menampilkan transaksi dikelompokkan berdasarkan tanggal
/// dengan kemampuan scroll infinite dan hapus per item.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  late final TransactionCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = sl<TransactionCubit>();
    _cubit.loadTransactions();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.navHistory),
        ),
        body: BlocBuilder<TransactionCubit, TransactionState>(
          builder: (context, state) {
            if (state is TransactionLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is TransactionError) {
              return EmptyState(
                icon: Icons.error_outline_rounded,
                title: AppStrings.errorTitle,
                subtitle: state.message,
              );
            }

            if (state is TransactionLoaded) {
              if (state.transactions.isEmpty) {
                return const EmptyState(
                  title: AppStrings.emptyTransaction,
                  subtitle: AppStrings.emptyTransactionSub,
                );
              }

              // Kelompokkan transaksi berdasarkan tanggal
              final grouped = _groupByDate(state.transactions);

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: grouped.length,
                itemBuilder: (context, index) {
                  final entry = grouped.entries.elementAt(index);
                  return _buildDateGroup(context, entry.key, entry.value);
                },
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  /// Mengelompokkan transaksi berdasarkan tanggal.
  Map<String, List<TransactionEntity>> _groupByDate(
    List<TransactionEntity> transactions,
  ) {
    final grouped = <String, List<TransactionEntity>>{};

    for (final tx in transactions) {
      final dateKey = DateFormatter.formatRelative(tx.date);
      grouped.putIfAbsent(dateKey, () => []).add(tx);
    }

    return grouped;
  }

  /// Membangun satu grup tanggal dengan daftar transaksinya.
  Widget _buildDateGroup(
    BuildContext context,
    String dateLabel,
    List<TransactionEntity> transactions,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header tanggal
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 8),
          child: Text(
            dateLabel,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontSize: 13,
                  color: Colors.grey,
                ),
          ),
        ),

        // Daftar transaksi
        ...transactions.map(
          (tx) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: TransactionCard(
              transaction: tx,
              onDelete: () => _confirmDelete(context, tx.id),
            ),
          ),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context, String id) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: AppStrings.deleteTransaction,
      message: AppStrings.confirmDelete,
    );
    if (confirmed) {
      _cubit.removeTransaction(id);
    }
  }
}
