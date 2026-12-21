import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:fintrack/presentation/cubits/category/category_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/entities/category_entity.dart';
import 'category_chip.dart';

/// Pemilih kategori pada form transaksi.
///
/// Kategori difilter dua kali: oleh [CategoryCubit] dan sekali lagi di sini
/// (double safety) berdasarkan [selectedType]. Butuh `BlocProvider<CategoryCubit>`
/// di atasnya.
class TransactionCategorySelector extends StatelessWidget {
  final TransactionType selectedType;
  final String? selectedCategoryId;
  final ValueChanged<CategoryEntity> onSelected;

  const TransactionCategorySelector({
    super.key,
    required this.selectedType,
    required this.selectedCategoryId,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = selectedType == TransactionType.income
        ? AppColors.income
        : AppColors.expense;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label dengan badge tipe aktif
        Row(
          children: [
            Text(
              AppStrings.category,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 14,
                  ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: activeColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                selectedType.label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: activeColor,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        BlocBuilder<CategoryCubit, CategoryState>(
          builder: (context, state) => _buildContent(state),
        ),
      ],
    );
  }

  /// Membangun konten kategori berdasarkan state cubit.
  Widget _buildContent(CategoryState state) {
    if (state is CategoryLoading) {
      return Container(
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(),
      );
    }

    if (state is CategoryLoaded) {
      final filteredCategories =
          state.categories.where((cat) => cat.type == selectedType).toList();

      if (filteredCategories.isEmpty) {
        return _buildEmptyState();
      }

      final activeColor = selectedType == TransactionType.income
          ? AppColors.income
          : AppColors.expense;

      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: filteredCategories.map((category) {
          final isSelected = selectedCategoryId == category.id;

          return CategoryChip(
            category: category,
            isSelected: isSelected,
            activeColor: activeColor,
            onTap: () => onSelected(category),
          );
        }).toList(),
      );
    }

    if (state is CategoryError) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.expense.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: AppColors.expense,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                AppStrings.categoryLoadFailed(state.message),
                style: const TextStyle(
                  color: AppColors.expense,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.warning,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              AppStrings.noCategoryForType(selectedType.label),
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
