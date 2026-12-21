import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'home_header.dart';
import 'home_section_header.dart';
import 'home_summary_card.dart';
import 'home_transaction_list.dart';

/// Isi tab Beranda: header, kartu ringkasan, dan daftar transaksi terbaru.
///
/// [transactionCubit] dipakai untuk pull-to-refresh dan aksi hapus; cubit
/// disediakan oleh [HomePage] lewat `BlocProvider.value`.
class HomeContent extends StatelessWidget {
  final TransactionCubit transactionCubit;
  final int maxTransactions;
  final VoidCallback onSeeAllTap;

  const HomeContent({
    super.key,
    required this.transactionCubit,
    required this.maxTransactions,
    required this.onSeeAllTap,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async => transactionCubit.loadTransactions(),
        child: BlocBuilder<TransactionCubit, TransactionState>(
          builder: (context, state) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              children: [
                const HomeHeader(),
                HomeSummaryCard(state: state),
                HomeSectionHeader(
                  state: state,
                  maxTransactions: maxTransactions,
                  onSeeAllTap: onSeeAllTap,
                ),
                HomeTransactionList(
                  transactionCubit: transactionCubit,
                  state: state,
                  maxTransactions: maxTransactions,
                  onSeeAllTap: onSeeAllTap,
                ),
                const SizedBox(height: 100),
              ],
            );
          },
        ),
      ),
    );
  }
}
