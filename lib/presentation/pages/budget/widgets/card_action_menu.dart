import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:material_ui/material_ui.dart';

/// Aksi yang tersedia di menu kartu anggaran.
enum CardAction { edit, delete }

/// Menu titik-tiga pada kartu anggaran: Edit / Hapus.
class CardActionMenu extends StatelessWidget {
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const CardActionMenu({
    super.key,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final iconColor = Theme.of(context).iconTheme.color;

    return PopupMenuButton<CardAction>(
      onSelected: (action) {
        switch (action) {
          case CardAction.edit:
            onEdit();
          case CardAction.delete:
            onDelete();
        }
      },
      icon: Icon(Icons.more_vert_rounded, size: 20, color: iconColor),
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: CardAction.edit,
          child: Row(
            children: [
              Icon(Icons.edit_rounded, size: 18),
              SizedBox(width: 10),
              Text(AppStrings.editAction),
            ],
          ),
        ),
        const PopupMenuItem(
          value: CardAction.delete,
          child: Row(
            children: [
              Icon(Icons.delete_rounded, size: 18, color: AppColors.expense),
              SizedBox(width: 10),
              Text(
                AppStrings.delete,
                style: TextStyle(color: AppColors.expense),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
