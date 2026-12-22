import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:fintrack/presentation/widgets/confirm_dialog.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:fintrack/presentation/widgets/transaction_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/transaction_entity.dart';
import '../add_transaction/add_transaction_page.dart';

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
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _cubit = sl<TransactionCubit>();
    _cubit.loadTransactions();
    _scrollController.addListener(_onScroll);
  }

  /// Muat halaman berikutnya saat scroll mendekati bawah.
  ///
  /// [TransactionCubit.loadMore] sudah menolak permintaan berulang saat
  /// masih memuat atau tidak ada halaman lagi, jadi listener ini aman.
  void _onScroll() {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;
    if (position.pixels >= position.maxScrollExtent - 240) {
      _cubit.loadMore();
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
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
              final grouped = _groupByDate(state.transactions).entries.toList();

              // Footer loader saat masih ada halaman berikutnya.
              final showFooter = state.hasMore || state.isLoadingMore;

              return ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: grouped.length + (showFooter ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index >= grouped.length) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    );
                  }

                  final entry = grouped[index];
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
              onTap: () => openTransactionEditor(context, initial: tx),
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
