import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_state.dart';
import 'package:material_ui/material_ui.dart';

/// Judul bagian "Transaksi Terakhir" beserta info jumlah dan tombol
/// "Lihat Semua".
///
/// Tombol hanya muncul jika masih ada transaksi yang tidak ditampilkan.
class HomeSectionHeader extends StatelessWidget {
  final TransactionState state;
  final int maxTransactions;
  final VoidCallback onSeeAllTap;

  const HomeSectionHeader({
    super.key,
    required this.state,
    required this.maxTransactions,
    required this.onSeeAllTap,
  });

  @override
  Widget build(BuildContext context) {
    // `state` adalah field widget, jadi type-nya tidak dipromosikan otomatis
    // oleh `is` (field promotion hanya untuk field privat). Ambil sekali
    // lewat switch, tidak perlu cast manual.
    final loaded = switch (state) {
      TransactionLoaded loaded => loaded,
      _ => null,
    };

    // Hanya tampil jika ada data
    final hasData = loaded != null && loaded.transactions.isNotEmpty;
    final loadedCount = hasData ? loaded.transactions.length : 0;

    // `hasMore` berasal dari pagination (query mengambil limit+1 baris),
    // jadi tidak perlu menebak dari jumlah yang sudah dimuat.
    final hasMore = loaded?.hasMore ?? false;
    final hasMoreThanLimit = hasMore || loadedCount > maxTransactions;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Title kiri
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.recentTransactions,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                ),
                // Info jumlah transaksi
                if (hasData)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      hasMoreThanLimit
                          ? AppStrings.showingRecentTransactions(
                              maxTransactions,
                            )
                          : AppStrings.transactionsThisMonth(loadedCount),
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 11,
                          ),
                    ),
                  ),
              ],
            ),
          ),

          // Tombol "Lihat Semua" hanya jika ada lebih dari batas
          if (hasMoreThanLimit)
            TextButton.icon(
              onPressed: onSeeAllTap,
              icon: const Icon(Icons.arrow_forward_rounded, size: 16),
              label: const Text(AppStrings.seeAll),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 4,
                ),
                foregroundColor: AppColors.primary,
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
