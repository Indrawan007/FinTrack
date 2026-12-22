import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:material_ui/material_ui.dart';

/// Dialog konfirmasi yang reusable.
///
/// Digunakan untuk konfirmasi aksi destruktif seperti
/// menghapus transaksi atau kategori.
class ConfirmDialog extends StatelessWidget {
  final String title;
  final String message;
  final String confirmText;
  final String cancelText;
  final Color confirmColor;

  const ConfirmDialog({
    super.key,
    required this.title,
    required this.message,
    this.confirmText = AppStrings.delete,
    this.cancelText = AppStrings.cancel,
    this.confirmColor = AppColors.expense,
  });

  /// Menampilkan dialog dan mengembalikan `true` jika user konfirmasi.
  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String confirmText = AppStrings.delete,
    String cancelText = AppStrings.cancel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => ConfirmDialog(
        title: title,
        message: message,
        confirmText: confirmText,
        cancelText: cancelText,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(
            cancelText,
            style: const TextStyle(color: AppColors.darkTextSecondary),
          ),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(
            confirmText,
            style: TextStyle(color: confirmColor, fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
