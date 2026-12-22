import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:material_ui/material_ui.dart';

/// Bagian tetap (chrome) bottom sheet anggaran: handle bar, header, dan
/// tombol aksi bawah.
///
/// Dipisah dari `add_budget_sheet.dart` supaya file itu hanya mengurus state
/// form (kategori, nominal, rentang tanggal, simpan).
class BudgetSheetHandleBar extends StatelessWidget {
  final bool isDark;

  const BudgetSheetHandleBar({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12, bottom: 4),
      width: 40,
      height: 4,
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

/// Header sheet: ikon, judul/subjudul (tambah atau edit), dan tombol tutup.
class BudgetSheetHeader extends StatelessWidget {
  final bool isEditing;
  final VoidCallback onClose;

  const BudgetSheetHeader({
    super.key,
    required this.isEditing,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isEditing ? Icons.edit_rounded : Icons.add_rounded,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isEditing ? AppStrings.editBudget : AppStrings.addBudget,
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                ),
                Text(
                  isEditing
                      ? AppStrings.editBudgetSub
                      : AppStrings.addBudgetSub,
                  style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 22),
            onPressed: onClose,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}

/// Baris tombol bawah: Batal + Simpan/Perbarui.
class BudgetSheetBottomActions extends StatelessWidget {
  final bool isEditing;
  final bool isDark;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const BudgetSheetBottomActions({
    super.key,
    required this.isEditing,
    required this.isDark,
    required this.onCancel,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            width: 0.5,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: onCancel,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(
                    color:
                        isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                child: const Text(AppStrings.cancel),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: onSave,
                icon: Icon(
                  isEditing ? Icons.check_rounded : Icons.add_rounded,
                  size: 20,
                ),
                label: Text(
                  isEditing ? AppStrings.updateAction : AppStrings.save,
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
