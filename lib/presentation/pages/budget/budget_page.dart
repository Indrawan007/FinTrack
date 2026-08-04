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
            if (state is BudgetLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is BudgetError) {
              return EmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Terjadi Kesalahan',
                subtitle: state.message,
              );
            }

            if (state is BudgetLoaded) {
              if (state.budgets.isEmpty) {
                return _EmptyBudgetState(
                  onAddTap: () => _showAddBudgetSheet(context),
                );
              }

              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // === Warning Alerts ===
                  if (state.overBudgets.isNotEmpty)
                    _BudgetAlert(
                      message:
                          '${state.overBudgets.length} kategori melebihi anggaran!',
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

                  // === Budget Cards ===
                  ...state.budgets.map(
                    (budget) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _BudgetCard(
                        budget: budget,
                        onEdit: () =>
                            _showAddBudgetSheet(context, budget: budget),
                        onDelete: () => _confirmDelete(context, budget),
                      ),
                    ),
                  ),
                ],
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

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

  void _confirmDelete(BuildContext context, BudgetEntity budget) async {
    final confirmed = await ConfirmDialog.show(
      context,
      title: 'Hapus Anggaran',
      message: 'Hapus anggaran untuk kategori "${budget.categoryName}"?',
    );

    if (confirmed) {
      _budgetCubit.deleteBudget(
        budget.id,
        month: budget.month,
        year: budget.year,
      );
    }
  }
}

// ============================================================
// INTERNAL WIDGETS
// ============================================================

/// Card untuk satu item budget dengan progress bar.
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
    final percentage = budget.usagePercentage.clamp(0.0, 1.0);
    final progressColor = budget.isOverBudget
        ? AppColors.expense
        : budget.isNearLimit
            ? AppColors.warning
            : AppColors.income;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: budget.isOverBudget
              ? AppColors.expense.withOpacity(0.3)
              : Theme.of(context).brightness == Brightness.dark
                  ? AppColors.darkBorder
                  : AppColors.lightBorder,
        ),
      ),
      child: Column(
        children: [
          // === Header Row ===
          Row(
            children: [
              // Icon
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: progressColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.category_rounded,
                  color: progressColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),

              // Category Name & Amounts
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      budget.categoryName ?? 'Kategori',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 15,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${CurrencyFormatter.format(budget.spentAmount)} '
                      'dari ${CurrencyFormatter.format(budget.limitAmount)}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 12,
                          ),
                    ),
                  ],
                ),
              ),

              // Status Badge
              if (budget.isOverBudget)
                _StatusBadge(
                  label: 'Melebihi',
                  color: AppColors.expense,
                )
              else if (budget.isNearLimit)
                _StatusBadge(
                  label: 'Hampir',
                  color: AppColors.warning,
                ),

              // Action Menu
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') onEdit();
                  if (value == 'delete') onDelete();
                },
                itemBuilder: (_) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_rounded, size: 18),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete_rounded,
                            size: 18, color: AppColors.expense),
                        SizedBox(width: 8),
                        Text('Hapus',
                            style: TextStyle(color: AppColors.expense)),
                      ],
                    ),
                  ),
                ],
                child: const Icon(Icons.more_vert_rounded, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // === Progress Bar ===
          Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: percentage,
                  backgroundColor: progressColor.withOpacity(0.15),
                  color: progressColor,
                  minHeight: 8,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '${(budget.usagePercentage * 100).toStringAsFixed(1)}% digunakan',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 11,
                          color: progressColor,
                        ),
                  ),
                  Text(
                    budget.isOverBudget
                        ? 'Kelebihan: ${CurrencyFormatter.format(budget.spentAmount - budget.limitAmount)}'
                        : 'Sisa: ${CurrencyFormatter.format(budget.remainingAmount)}',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          fontSize: 11,
                          color: progressColor,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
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
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.3)),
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

class _EmptyBudgetState extends StatelessWidget {
  final VoidCallback onAddTap;

  const _EmptyBudgetState({required this.onAddTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const EmptyState(
          icon: Icons.savings_rounded,
          title: 'Belum Ada Anggaran',
          subtitle:
              'Tetapkan anggaran per kategori untuk mengontrol pengeluaran',
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: onAddTap,
          icon: const Icon(Icons.add_rounded),
          label: const Text('Buat Anggaran'),
        ),
      ],
    );
  }
}

/// Bottom sheet untuk menambah/edit budget.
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

  bool get isEditing => widget.existingBudget != null;

  @override
  void initState() {
    super.initState();
    _categoryCubit = sl<CategoryCubit>();
    _categoryCubit.loadCategories(type: TransactionType.expense);

    if (isEditing) {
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
    return BlocProvider.value(
      value: _categoryCubit,
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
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
                    color: AppColors.lightBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Title
              Text(
                isEditing ? 'Edit Anggaran' : 'Tambah Anggaran',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 20),

              // Category Picker
              if (!isEditing) ...[
                Text(
                  'Kategori Pengeluaran',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 14,
                      ),
                ),
                const SizedBox(height: 8),
                BlocBuilder<CategoryCubit, CategoryState>(
                  builder: (context, state) {
                    if (state is CategoryLoaded) {
                      return Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: state.categories.map((cat) {
                          final isSelected = _selectedCategory?.id == cat.id;
                          return FilterChip(
                            selected: isSelected,
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  IconMapper.getIcon(cat.icon),
                                  size: 16,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(cat.name),
                              ],
                            ),
                            onSelected: (_) =>
                                setState(() => _selectedCategory = cat),
                            selectedColor: AppColors.primary,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          );
                        }).toList(),
                      );
                    }
                    return const CircularProgressIndicator();
                  },
                ),
                const SizedBox(height: 16),
              ],

              // Amount Input
              Text(
                'Batas Anggaran',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 14,
                    ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  prefixText: 'Rp ',
                  hintText: '1.000.000',
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Masukkan jumlah anggaran';
                  }
                  if (double.tryParse(value) == null ||
                      double.parse(value) <= 0) {
                    return 'Jumlah harus lebih dari 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Save Button
              ElevatedButton(
                onPressed: _saveBudget,
                child: Text(isEditing ? 'Perbarui' : 'Simpan'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _saveBudget() {
    if (!_formKey.currentState!.validate()) return;

    if (!isEditing && _selectedCategory == null) {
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
