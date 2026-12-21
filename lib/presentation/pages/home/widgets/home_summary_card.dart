import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:fintrack/presentation/widgets/summary_card.dart';
import 'package:material_ui/material_ui.dart';

/// Kartu ringkasan saldo di Beranda.
///
/// Selama data belum termuat (initial/loading/error) nilainya ditampilkan 0
/// agar layout tidak melompat.
class HomeSummaryCard extends StatelessWidget {
  final TransactionState state;

  const HomeSummaryCard({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    if (state is TransactionLoaded) {
      final loaded = state as TransactionLoaded;
      return SummaryCard(
        balance: loaded.balance,
        totalIncome: loaded.totalIncome,
        totalExpense: loaded.totalExpense,
      );
    }

    return const SummaryCard(
      balance: 0,
      totalIncome: 0,
      totalExpense: 0,
    );
  }
}
