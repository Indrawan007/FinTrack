import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/presentation/cubits/budget/budget_cubit.dart';
import 'package:fintrack/presentation/cubits/budget/budget_state.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:fintrack/presentation/cubits/category/category_state.dart';
import 'package:fintrack/presentation/widgets/confirm_dialog.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:fintrack/presentation/widgets/icon_mapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/entites/budget_entity.dart';
import '../../../domain/entites/category_entity.dart';

/// Halaman manajemen anggaran (budget) per kategori.
///
/// Fitur:
/// - Lihat semua budget beserta progress penggunaan
/// - Tambah/edit budget per kategori
/// - Hapus budget
/// - Indikator visual untuk budget yang hampir/melebihi limit
class BudgetPage extends StatefulWidget {
  const BudgetPage({super.key});

  @override
  State<BudgetPage> createState() => _BudgetPageState();
}

class _BudgetPageState extends State<BudgetPage> {
  late final BudgetCubit _budgetCubit;

  @override
  void initState() {
    super.initState();
    _budgetCubit = sl<BudgetCubit>();
    _budgetCubit.loadBudgets();
  }

  @override
  void dispose() {
    _budgetCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _budgetCubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Anggaran'),
          actions: [
            IconButton(
              icon: const Icon(Icons.add_rounded),
              tooltip: 'Tambah Anggaran',
              onPressed: () => _showAddBudgetSheet(context),
            ),
          ],
        ),
        body: BlocBuilder<BudgetCubit, BudgetState>(
          builder: (context, state) {
            return switch (state) {
              BudgetLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
              BudgetError(:final message) => EmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'Terjadi Kesalahan',
                  subtitle: message,
                ),
              BudgetLoaded(:final budgets) => budgets.isEmpty
                  ? _EmptyBudgetState(
                      onAddTap: () => _showAddBudgetSheet(context),
                    )
                  : _BudgetListView(
                      state: state,
                      onEdit: (budget) =>
                          _showAddBudgetSheet(context, budget: budget),
                      onDelete: (budget) => _confirmDelete(context, budget),
                    ),
              _ => const SizedBox.shrink(),
            };
          },
        ),
      ),
    );
  }

  // ── Navigation ──────────────────────────────────────────────

  void _showAddBudgetSheet(BuildContext context, {BudgetEntity? budget}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: _budgetCubit,
        child: _AddBudgetSheet(existingBudget: budget),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    BudgetEntity budget,
  ) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Hapus Anggaran',
      message: 'Hapus anggaran untuk kategori "${budget.categoryName}"?',
    );

    if (confirmed && context.mounted) {
      _budgetCubit.deleteBudget(
        budget.id,
        month: budget.month,
        year: budget.year,
      );
    }
  }
}

// ============================================================
// _BudgetListView
// ============================================================

/// Widget daftar budget beserta alert.
class _BudgetListView extends StatelessWidget {
  final BudgetLoaded state;
  final void Function(BudgetEntity) onEdit;
  final void Function(BudgetEntity) onDelete;

  const _BudgetListView({
    required this.state,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Alerts ──
        if (state.overBudgets.isNotEmpty)
          _BudgetAlert(
            message: '${state.overBudgets.length} kategori melebihi anggaran!',
            color: AppColors.expense,
            icon: Icons.warning_rounded,
          ),
        if (state.nearLimitBudgets.isNotEmpty)
          _BudgetAlert(
            message:
                '${state.nearLimitBudgets.length} kategori mendekati batas anggaran.',
            color: AppColors.warning,
            icon: Icons.info_rounded,
          ),
        const SizedBox(height: 8),

        // ── Budget Cards ──
        ...state.budgets.map(
          (budget) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _BudgetCard(
              budget: budget,
              onEdit: () => onEdit(budget),
              onDelete: () => onDelete(budget),
            ),
          ),
        ),

        // Bottom spacing agar tidak tertutup nav bar
        const SizedBox(height: 80),
      ],
    );
  }
}

// ============================================================
// _BudgetCard
// ============================================================

/// Card satu item budget dengan progress bar penggunaan.
class _BudgetCard extends StatelessWidget {
  final BudgetEntity budget;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _BudgetCard({
    required this.budget,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Warna progress bergantung kondisi anggaran
    final progressColor = budget.isOverBudget
        ? AppColors.expense
        : budget.isNearLimit
            ? AppColors.warning
            : AppColors.income;

    // Warna border card
    final borderColor = budget.isOverBudget
        ? AppColors.expense.withValues(alpha: 0.4)
        : isDark
            ? AppColors.darkBorder
            : AppColors.lightBorder;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        children: [
          // ── Header ──
          _buildHeader(context, theme, progressColor),
          const SizedBox(height: 14),

          // ── Progress Bar ──
          _buildProgressBar(context, theme, progressColor),
        ],
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    ThemeData theme,
    Color progressColor,
  ) {
    return Row(
      children: [
        // Icon kategori
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: progressColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.category_rounded,
            color: progressColor,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),

        // Nama kategori & jumlah
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                budget.categoryName ?? 'Kategori',
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 15),
              ),
              const SizedBox(height: 2),
              Text(
                '${CurrencyFormatter.format(budget.spentAmount)} '
                'dari ${CurrencyFormatter.format(budget.limitAmount)}',
                // ✅ FIX: Gunakan theme.textTheme bukan AppColors
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),

        // Status badge
        if (budget.isOverBudget)
          const _StatusBadge(label: 'Melebihi', color: AppColors.expense)
        else if (budget.isNearLimit)
          const _StatusBadge(label: 'Hampir', color: AppColors.warning),

        // Action menu
        _CardActionMenu(onEdit: onEdit, onDelete: onDelete),
      ],
    );
  }

  Widget _buildProgressBar(
    BuildContext context,
    ThemeData theme,
    Color progressColor,
  ) {
    final percentage = budget.usagePercentage.clamp(0.0, 1.0);

    return Column(
      children: [
        // Bar
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: percentage,
            backgroundColor: progressColor.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            minHeight: 8,
          ),
        ),
        const SizedBox(height: 8),

        // Label bawah progress bar
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${(budget.usagePercentage * 100).toStringAsFixed(1)}% digunakan',
              // ✅ FIX: Warna dari progressColor melalui theme
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 11,
                color: progressColor,
              ),
            ),
            Text(
              budget.isOverBudget
                  ? 'Lebih: ${CurrencyFormatter.format(budget.spentAmount - budget.limitAmount)}'
                  : 'Sisa: ${CurrencyFormatter.format(budget.remainingAmount)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 11,
                color: progressColor,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ============================================================
// _CardActionMenu
// ============================================================

/// Popup menu aksi (Edit / Hapus) pada card budget.
class _CardActionMenu extends StatelessWidget {
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CardActionMenu({required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    // ✅ FIX: Gunakan theme.iconTheme.color bukan AppColors.textSecondary
    final iconColor = Theme.of(context).iconTheme.color;

    return PopupMenuButton<_CardAction>(
      onSelected: (action) {
        switch (action) {
          case _CardAction.edit:
            onEdit();
          case _CardAction.delete:
            onDelete();
        }
      },
      icon: Icon(Icons.more_vert_rounded, size: 20, color: iconColor),
      itemBuilder: (_) => [
        const PopupMenuItem(
          value: _CardAction.edit,
          child: Row(
            children: [
              Icon(Icons.edit_rounded, size: 18),
              SizedBox(width: 10),
              Text('Edit'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: _CardAction.delete,
          child: Row(
            children: [
              Icon(Icons.delete_rounded, size: 18, color: AppColors.expense),
              SizedBox(width: 10),
              Text(
                'Hapus',
                style: TextStyle(color: AppColors.expense),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Enum untuk aksi popup menu card budget.
enum _CardAction { edit, delete }

// ============================================================
// _StatusBadge
// ============================================================

/// Badge status kecil (Melebihi / Hampir) di pojok card.
class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ============================================================
// _BudgetAlert
// ============================================================

/// Banner peringatan di atas daftar budget.
class _BudgetAlert extends StatelessWidget {
  final String message;
  final Color color;
  final IconData icon;

  const _BudgetAlert({
    required this.message,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: color,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// _EmptyBudgetState
// ============================================================

/// Widget state kosong saat belum ada budget yang dibuat.
class _EmptyBudgetState extends StatelessWidget {
  final VoidCallback onAddTap;

  const _EmptyBudgetState({required this.onAddTap});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const EmptyState(
              icon: Icons.savings_rounded,
              title: 'Belum Ada Anggaran',
              subtitle:
                  'Tetapkan anggaran per kategori untuk mengontrol pengeluaran',
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onAddTap,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Buat Anggaran'),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// _AddBudgetSheet
// ============================================================

/// Bottom sheet untuk menambah atau mengedit budget.
class _AddBudgetSheet extends StatefulWidget {
  final BudgetEntity? existingBudget;

  const _AddBudgetSheet({this.existingBudget});

  @override
  State<_AddBudgetSheet> createState() => _AddBudgetSheetState();
}

class _AddBudgetSheetState extends State<_AddBudgetSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  late final CategoryCubit _categoryCubit;
  CategoryEntity? _selectedCategory;

  bool get _isEditing => widget.existingBudget != null;

  @override
  void initState() {
    super.initState();
    _categoryCubit = sl<CategoryCubit>();
    _categoryCubit.loadCategories(type: TransactionType.expense);

    // Pre-fill jika mode edit
    if (_isEditing) {
      _amountController.text =
          widget.existingBudget!.limitAmount.toStringAsFixed(0);
    }
  }

  @override
  void dispose() {
    _amountController.dispose();
    _categoryCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return BlocProvider.value(
      value: _categoryCubit,
      child: Container(
        decoration: BoxDecoration(
          // ✅ FIX: Gunakan theme.scaffoldBackgroundColor
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    // ✅ FIX: Gunakan theme-aware color
                    color:
                        isDark ? AppColors.darkBorder : AppColors.lightBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── Title ──
              Text(
                _isEditing ? 'Edit Anggaran' : 'Tambah Anggaran',
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 20),

              // ── Category Picker (hanya saat tambah baru) ──
              if (!_isEditing) ...[
                Text(
                  'Kategori Pengeluaran',
                  style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 8),
                _CategoryPicker(
                  selectedCategory: _selectedCategory,
                  onSelect: (cat) => setState(() => _selectedCategory = cat),
                ),
                const SizedBox(height: 16),
              ],

              // ── Amount Input ──
              Text(
                'Batas Anggaran',
                style: theme.textTheme.titleMedium?.copyWith(fontSize: 14),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  prefixText: 'Rp ',
                  hintText: '1000000',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Masukkan jumlah anggaran';
                  }
                  final parsed = double.tryParse(value);
                  if (parsed == null || parsed <= 0) {
                    return 'Jumlah harus lebih dari 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // ── Save Button ──
              ElevatedButton(
                onPressed: _saveBudget,
                child: Text(_isEditing ? 'Perbarui' : 'Simpan Anggaran'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _saveBudget() {
    if (!_formKey.currentState!.validate()) return;

    // Validasi kategori (hanya saat tambah baru)
    if (!_isEditing && _selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih kategori terlebih dahulu'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final now = DateTime.now();
    final amount = double.parse(_amountController.text);

    final budget = BudgetEntity(
      id: widget.existingBudget?.id ?? const Uuid().v4(),
      categoryId: widget.existingBudget?.categoryId ?? _selectedCategory!.id,
      categoryName:
          widget.existingBudget?.categoryName ?? _selectedCategory!.name,
      limitAmount: amount,
      month: now.month,
      year: now.year,
      createdAt: DateTime.now(),
    );

    context.read<BudgetCubit>().saveBudget(budget);
    Navigator.pop(context);
  }
}

// ============================================================
// _CategoryPicker
// ============================================================

/// Widget pemilih kategori (chip wrap) untuk form budget.
class _CategoryPicker extends StatelessWidget {
  final CategoryEntity? selectedCategory;
  final void Function(CategoryEntity) onSelect;

  const _CategoryPicker({
    required this.selectedCategory,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CategoryCubit, CategoryState>(
      builder: (context, state) {
        if (state is CategoryLoading) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (state is CategoryLoaded) {
          if (state.categories.isEmpty) {
            return const Text('Tidak ada kategori pengeluaran.');
          }

          return Wrap(
            spacing: 8,
            runSpacing: 8,
            children: state.categories.map((cat) {
              final isSelected = selectedCategory?.id == cat.id;

              return FilterChip(
                selected: isSelected,
                showCheckmark: false,
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      IconMapper.getIcon(cat.icon),
                      size: 16,
                      // ✅ FIX: Gunakan color kondisional
                      color: isSelected
                          ? Colors.white
                          : Theme.of(context).iconTheme.color,
                    ),
                    const SizedBox(width: 6),
                    Text(cat.name),
                  ],
                ),
                onSelected: (_) => onSelect(cat),
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: isSelected
                      ? Colors.white
                      : Theme.of(context).textTheme.bodyLarge?.color,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                ),
              );
            }).toList(),
          );
        }

        if (state is CategoryError) {
          return Text(
            'Gagal memuat kategori: ${state.message}',
            style: const TextStyle(color: AppColors.expense),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }
}
