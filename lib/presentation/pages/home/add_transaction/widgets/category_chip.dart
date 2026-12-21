import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/presentation/widgets/icon_mapper.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../../domain/entities/category_entity.dart';

/// Chip untuk satu item kategori pada halaman transaksi.
///
/// Dipisah dari `add_transaction_page.dart` agar bisa dipakai ulang
/// (mis. di halaman kelola kategori) dan mudah diuji.
class CategoryChip extends StatelessWidget {
  final CategoryEntity category;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  const CategoryChip({
    super.key,
    required this.category,
    required this.isSelected,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? activeColor.withValues(alpha: 0.12)
                : (isDark ? AppColors.darkSurface : AppColors.lightBackground),
            border: Border.all(
              color: isSelected
                  ? activeColor
                  : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
              width: isSelected ? 2 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                IconMapper.getIcon(category.icon),
                size: 18,
                color: isSelected ? activeColor : theme.iconTheme.color,
              ),
              const SizedBox(width: 6),
              Text(
                category.name,
                style: TextStyle(
                  color: isSelected
                      ? activeColor
                      : theme.textTheme.bodyLarge?.color,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
