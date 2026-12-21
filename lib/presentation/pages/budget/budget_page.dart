import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/budget_notifier_service.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/presentation/cubits/budget/budget_cubit.dart';
import 'package:fintrack/presentation/cubits/budget/budget_state.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:fintrack/presentation/cubits/category/category_state.dart';
import 'package:fintrack/presentation/widgets/budget_summary_dialog.dart';
import 'package:fintrack/presentation/widgets/confirm_dialog.dart';
import 'package:fintrack/presentation/widgets/empty_state.dart';
import 'package:fintrack/presentation/widgets/icon_mapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../domain/entities/budget_entity.dart';
import '../../../domain/entities/category_entity.dart';

/// Halaman manajemen anggaran (budget) per kategori.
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
          title: const Text(AppStrings.titleBudget),
          actions: [
            // Test notifikasi manual
            IconButton(
              icon: const Icon(Icons.notifications_active_rounded),
              tooltip: AppStrings.checkBudgetNotification,
              onPressed: () async {
                await sl<BudgetNotifierService>().resetAllFlags();
                await sl<BudgetNotifierService>().checkAllBudgets();

                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(AppStrings.budgetCheckDone),
                      behavior: SnackBarBehavior.floating,
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.add_rounded),
              tooltip: AppStrings.addBudget,
              onPressed: () => _showAddBudgetSheet(context),
            ),
          ],
        ),
        body: BlocConsumer<BudgetCubit, BudgetState>(
          listener: (context, state) {
            // Show dialog summary untuk budget yang baru expired
            if (state is BudgetLoaded && state.recentlyExpired.isNotEmpty) {
              Future.delayed(const Duration(milliseconds: 500), () {
                if (context.mounted) {
                  BudgetSummaryDialog.show(
                    context,
                    expiredBudgets: state.recentlyExpired,
                    onDismiss: () {
                      context.read<BudgetCubit>().dismissExpiredSummary();
                    },
                  );
                }
              });
            }
          },
          builder: (context, state) {
            return switch (state) {
              BudgetLoading() => const Center(
                  child: CircularProgressIndicator(),
                ),
              BudgetError(:final message) => EmptyState(
                  icon: Icons.error_outline_rounded,
                  title: AppStrings.errorTitle,
                  subtitle: message,
                ),
              BudgetLoaded(:final budgets) => budgets.isEmpty
                  ? _EmptyBudgetState(
                      onAddTap: () => _showAddBudgetSheet(context),
                    )
                  : _BudgetListView(
                      state: state,
                      onEdit: (b) => _showAddBudgetSheet(context, budget: b),
                      onDelete: (b) => _confirmDelete(context, b),
                    ),
              _ => const SizedBox.shrink(),
            };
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
      enableDrag: true,
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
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
      title: AppStrings.deleteBudget,
      message: AppStrings.deleteBudgetConfirm(budget.categoryName ?? ''),
    );

    // ✅ FIX: deleteBudget hanya butuh ID, tidak perlu month/year
    if (confirmed && context.mounted) {
      _budgetCubit.deleteBudget(budget.id);
    }
  }
}

// ============================================================
// _BudgetListView
// ============================================================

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
        if (state.overBudgets.isNotEmpty)
          _BudgetAlert(
            message: '${state.overBudgets.length} kategori melebihi anggaran!',
            color: AppColors.expense,
            icon: Icons.warning_rounded,
          ),
        if (state.nearLimitBudgets.isNotEmpty)
          _BudgetAlert(
            message:
                '${state.nearLimitBudgets.length} kategori mendekati batas.',
            color: AppColors.warning,
            icon: Icons.info_rounded,
          ),
        const SizedBox(height: 8),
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
        const SizedBox(height: 80),
      ],
    );
  }
}

// ============================================================
// _BudgetCard
// ============================================================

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

    final progressColor = budget.isOverBudget
        ? AppColors.expense
        : budget.isNearLimit
            ? AppColors.warning
            : AppColors.income;

    final borderColor = budget.isOverBudget
        ? AppColors.expense.withOpacity(0.4)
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
          _buildHeader(context, theme, progressColor),
          const SizedBox(height: 10),
          _buildTimeInfo(context, theme),
          const SizedBox(height: 14),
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
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: progressColor.withOpacity(0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.category_rounded,
            color: progressColor,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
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
                style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
              ),
            ],
          ),
        ),
        if (budget.isOverBudget)
          _StatusBadge(label: 'Melebihi', color: AppColors.expense)
        else if (budget.isNearLimit)
          _StatusBadge(label: 'Hampir', color: AppColors.warning),
        _CardActionMenu(onEdit: onEdit, onDelete: onDelete),
      ],
    );
  }

  Widget _buildTimeInfo(BuildContext context, ThemeData theme) {
    final daysLeft = budget.daysRemaining;
    final isUrgent = daysLeft <= 3 && daysLeft > 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.06),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.schedule_rounded,
            size: 12,
            color: AppColors.primary,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              '${DateFormatter.formatShort(budget.startDate)} - '
              '${DateFormatter.formatShort(budget.endDate)}',
              style: theme.textTheme.bodyMedium?.copyWith(
                fontSize: 10,
                color: AppColors.primary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            daysLeft > 0 ? '$daysLeft hari lagi' : 'Berakhir',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: isUrgent ? AppColors.expense : AppColors.primary,
            ),
          ),
        ],
      ),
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
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: percentage,
            backgroundColor: progressColor.withOpacity(0.15),
            valueColor: AlwaysStoppedAnimation<Color>(progressColor),
            minHeight: 8,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${(budget.usagePercentage * 100).toStringAsFixed(1)}% digunakan',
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

class _CardActionMenu extends StatelessWidget {
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CardActionMenu({required this.onEdit, required this.onDelete});

  @override
  Widget build(BuildContext context) {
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
        PopupMenuItem(
          value: _CardAction.delete,
          child: Row(
            children: [
              Icon(Icons.delete_rounded, size: 18, color: AppColors.expense),
              const SizedBox(width: 10),
              Text('Hapus', style: TextStyle(color: AppColors.expense)),
            ],
          ),
        ),
      ],
    );
  }
}

enum _CardAction { edit, delete }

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
        color: color.withOpacity(0.12),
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

class _AddBudgetSheet extends StatefulWidget {
  final BudgetEntity? existingBudget;

  const _AddBudgetSheet({this.existingBudget});

  @override
  State<_AddBudgetSheet> createState() => _AddBudgetSheetState();
}

class _AddBudgetSheetState extends State<_AddBudgetSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _scrollController = ScrollController();

  late final CategoryCubit _categoryCubit;

  CategoryEntity? _selectedCategory;

  // Date range state
  late DateTime _startDate;
  late DateTime _endDate;

  bool get _isEditing => widget.existingBudget != null;

  @override
  void initState() {
    super.initState();
    _categoryCubit = sl<CategoryCubit>();
    _categoryCubit.loadCategories(type: TransactionType.expense);

    if (_isEditing) {
      final b = widget.existingBudget!;
      _amountController.text = _formatNumber(
        b.limitAmount.toInt().toString(),
      );
      _startDate = b.startDate;
      _endDate = b.endDate;
    } else {
      // Default: bulan berjalan
      final now = DateTime.now();
      _startDate = DateTime(now.year, now.month, 1);
      _endDate = DateTime(now.year, now.month + 1, 0);
    }

    _amountController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _amountController.dispose();
    _scrollController.dispose();
    _categoryCubit.close();
    super.dispose();
  }

  String _formatNumber(String value) {
    if (value.isEmpty) return '';
    final buffer = StringBuffer();
    final digits = value.replaceAll('.', '');
    for (int i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }

  double get _parsedAmount {
    final cleaned = _amountController.text.replaceAll('.', '');
    return double.tryParse(cleaned) ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final mediaQuery = MediaQuery.of(context);

    return BlocProvider.value(
      value: _categoryCubit,
      child: Container(
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(24),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.only(bottom: mediaQuery.viewInsets.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHandleBar(isDark),
              _buildHeader(theme),
              Flexible(
                child: Form(
                  key: _formKey,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    physics: const ClampingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!_isEditing) ...[
                          _SectionLabel(text: 'Kategori Pengeluaran'),
                          const SizedBox(height: 10),
                          _CategoryGrid(
                            selectedCategory: _selectedCategory,
                            onSelect: (cat) =>
                                setState(() => _selectedCategory = cat),
                          ),
                          const SizedBox(height: 20),
                        ] else ...[
                          _CategoryInfoCard(
                            categoryName:
                                widget.existingBudget!.categoryName ?? '',
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Amount
                        _SectionLabel(text: 'Batas Anggaran'),
                        const SizedBox(height: 10),
                        _AmountInput(controller: _amountController),

                        // Date Range
                        const SizedBox(height: 20),
                        _SectionLabel(text: 'Rentang Waktu'),
                        const SizedBox(height: 10),
                        _DateRangePicker(
                          startDate: _startDate,
                          endDate: _endDate,
                          onChanged: (start, end) {
                            setState(() {
                              _startDate = start;
                              _endDate = end;
                            });
                          },
                        ),

                        const SizedBox(height: 12),
                        _QuickRangePresets(onSelect: (start, end) {
                          setState(() {
                            _startDate = start;
                            _endDate = end;
                          });
                        }),

                        // Preview
                        if (_parsedAmount > 0) ...[
                          const SizedBox(height: 16),
                          _BudgetPreview(
                            amount: _parsedAmount,
                            startDate: _startDate,
                            endDate: _endDate,
                          ),
                        ],

                        const SizedBox(height: 16),
                        _QuickAmountButtons(onSelect: (amount) {
                          _amountController.text = _formatNumber(
                            amount.toString(),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ),
              _buildBottomActions(context, theme, isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHandleBar(bool isDark) {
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

  Widget _buildHeader(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _isEditing ? Icons.edit_rounded : Icons.add_rounded,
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
                  _isEditing ? 'Edit Anggaran' : 'Tambah Anggaran',
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                ),
                Text(
                  _isEditing
                      ? 'Perbarui anggaran yang ada'
                      : 'Tetapkan batas pengeluaran per kategori',
                  style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, size: 22),
            onPressed: () => Navigator.pop(context),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActions(
    BuildContext context,
    ThemeData theme,
    bool isDark,
  ) {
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
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  side: BorderSide(
                    color:
                        isDark ? AppColors.darkBorder : AppColors.lightBorder,
                  ),
                ),
                child: const Text('Batal'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: ElevatedButton.icon(
                onPressed: _saveBudget,
                icon: Icon(
                  _isEditing ? Icons.check_rounded : Icons.add_rounded,
                  size: 20,
                ),
                label: Text(_isEditing ? 'Perbarui' : 'Simpan'),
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

  void _saveBudget() {
    if (!_formKey.currentState!.validate()) return;

    if (!_isEditing && _selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️  Pilih kategori terlebih dahulu'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_endDate.isBefore(_startDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⚠️  Tanggal akhir harus setelah tanggal mulai'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final budget = BudgetEntity(
      id: widget.existingBudget?.id ?? const Uuid().v4(),
      categoryId: widget.existingBudget?.categoryId ?? _selectedCategory!.id,
      categoryName:
          widget.existingBudget?.categoryName ?? _selectedCategory!.name,
      limitAmount: _parsedAmount,
      startDate: _startDate,
      endDate: _endDate,
      createdAt: DateTime.now(),
    );

    context.read<BudgetCubit>().saveBudget(budget);
    Navigator.pop(context);
  }
}

// ============================================================
// _SectionLabel
// ============================================================

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel({required this.text});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
    );
  }
}

// ============================================================
// _CategoryGrid
// ============================================================

class _CategoryGrid extends StatelessWidget {
  final CategoryEntity? selectedCategory;
  final void Function(CategoryEntity) onSelect;

  const _CategoryGrid({
    required this.selectedCategory,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CategoryCubit, CategoryState>(
      builder: (context, state) {
        if (state is CategoryLoading) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (state is CategoryLoaded) {
          if (state.categories.isEmpty) {
            return _buildEmptyHint();
          }

          return LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount =
                  (constraints.maxWidth / 110).floor().clamp(3, 4);

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: state.categories.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.0,
                ),
                itemBuilder: (context, index) {
                  final cat = state.categories[index];
                  final isSelected = selectedCategory?.id == cat.id;
                  return _CategoryTile(
                    category: cat,
                    isSelected: isSelected,
                    onTap: () => onSelect(cat),
                  );
                },
              );
            },
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildEmptyHint() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Row(
        children: [
          Icon(Icons.info_outline_rounded, color: AppColors.warning, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Belum ada kategori pengeluaran.',
              style: TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  final CategoryEntity category;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryTile({
    required this.category,
    required this.isSelected,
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
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary
                : (isDark ? AppColors.darkSurface : AppColors.lightBackground),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? AppColors.primary
                  : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
              width: isSelected ? 2 : 1,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                IconMapper.getIcon(category.icon),
                size: 22,
                color: isSelected ? Colors.white : theme.iconTheme.color,
              ),
              const SizedBox(height: 4),
              Flexible(
                child: Text(
                  category.name,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                    color: isSelected
                        ? Colors.white
                        : theme.textTheme.bodyLarge?.color,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryInfoCard extends StatelessWidget {
  final String categoryName;
  const _CategoryInfoCard({required this.categoryName});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.category_rounded,
              color: AppColors.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kategori',
                  style: theme.textTheme.bodyMedium?.copyWith(fontSize: 11),
                ),
                const SizedBox(height: 2),
                Text(
                  categoryName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontSize: 15,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================
// _AmountInput
// ============================================================

class _AmountInput extends StatelessWidget {
  final TextEditingController controller;

  const _AmountInput({required this.controller});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        _ThousandsSeparatorFormatter(),
      ],
      style: theme.textTheme.headlineMedium?.copyWith(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: AppColors.primary,
      ),
      decoration: InputDecoration(
        prefixIcon: Padding(
          padding: const EdgeInsets.only(left: 16, right: 8),
          child: Text(
            'Rp',
            style: theme.textTheme.titleLarge?.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        prefixIconConstraints: const BoxConstraints(minWidth: 0),
        hintText: '0',
        hintStyle: theme.textTheme.headlineMedium?.copyWith(
          fontSize: 22,
          color: theme.hintColor.withOpacity(0.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      ),
      validator: (value) {
        if (value == null || value.isEmpty) return 'Masukkan jumlah';
        final cleaned = value.replaceAll('.', '');
        final parsed = double.tryParse(cleaned);
        if (parsed == null || parsed <= 0) {
          return 'Jumlah harus lebih dari 0';
        }
        return null;
      },
    );
  }
}

class _ThousandsSeparatorFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    final cleaned = newValue.text.replaceAll('.', '');
    if (int.tryParse(cleaned) == null) return oldValue;

    final buffer = StringBuffer();
    for (int i = 0; i < cleaned.length; i++) {
      if (i > 0 && (cleaned.length - i) % 3 == 0) buffer.write('.');
      buffer.write(cleaned[i]);
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

// ============================================================
// _DateRangePicker
// ============================================================

class _DateRangePicker extends StatelessWidget {
  final DateTime startDate;
  final DateTime endDate;
  final void Function(DateTime start, DateTime end) onChanged;

  const _DateRangePicker({
    required this.startDate,
    required this.endDate,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final duration = endDate.difference(startDate).inDays + 1;

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _DateCard(
                label: 'Dari',
                date: startDate,
                onTap: () => _pickStartDate(context),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(
                Icons.arrow_forward_rounded,
                size: 18,
                color: AppColors.primary,
              ),
            ),
            Expanded(
              child: _DateCard(
                label: 'Sampai',
                date: endDate,
                onTap: () => _pickEndDate(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                'Durasi: $duration hari',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _pickStartDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      locale: const Locale('id', 'ID'),
    );
    if (picked != null) {
      final newEnd = picked.isAfter(endDate)
          ? picked.add(const Duration(days: 30))
          : endDate;
      onChanged(picked, newEnd);
    }
  }

  Future<void> _pickEndDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: endDate,
      firstDate: startDate,
      lastDate: DateTime(2030),
      locale: const Locale('id', 'ID'),
    );
    if (picked != null) {
      onChanged(startDate, picked);
    }
  }
}

class _DateCard extends StatelessWidget {
  final String label;
  final DateTime date;
  final VoidCallback onTap;

  const _DateCard({
    required this.label,
    required this.date,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? AppColors.darkBorder : AppColors.lightBorder;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: borderColor),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 12,
                    color: theme.textTheme.bodyMedium?.color,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${date.day}/${date.month}/${date.year}',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================
// _QuickRangePresets
// ============================================================

class _QuickRangePresets extends StatelessWidget {
  final void Function(DateTime start, DateTime end) onSelect;

  const _QuickRangePresets({required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    final presets = [
      (
        'Minggu ini',
        now.subtract(Duration(days: now.weekday - 1)),
        now.add(Duration(days: 7 - now.weekday)),
      ),
      (
        'Bulan ini',
        DateTime(now.year, now.month, 1),
        DateTime(now.year, now.month + 1, 0),
      ),
      (
        '3 Bulan',
        now,
        DateTime(now.year, now.month + 3, now.day),
      ),
      (
        '1 Tahun',
        now,
        DateTime(now.year + 1, now.month, now.day),
      ),
    ];

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: presets.map((preset) {
        final (label, start, end) = preset;
        return _PresetChip(label: label, onTap: () => onSelect(start, end));
      }).toList(),
    );
  }
}

class _PresetChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _PresetChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.primary.withOpacity(0.2)),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// _BudgetPreview
// ============================================================

class _BudgetPreview extends StatelessWidget {
  final double amount;
  final DateTime startDate;
  final DateTime endDate;

  const _BudgetPreview({
    required this.amount,
    required this.startDate,
    required this.endDate,
  });

  @override
  Widget build(BuildContext context) {
    final totalDays = endDate.difference(startDate).inDays + 1;
    final perDay = totalDays > 0 ? amount / totalDays : 0.0;
    final perWeek = perDay * 7;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.income.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.income.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.lightbulb_rounded,
                color: AppColors.income,
                size: 16,
              ),
              const SizedBox(width: 6),
              Text(
                'Estimasi Pengeluaran',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: AppColors.income,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _PreviewItem(label: 'Per Minggu', value: perWeek),
              ),
              Container(
                width: 1,
                height: 32,
                color: AppColors.income.withOpacity(0.2),
              ),
              Expanded(
                child: _PreviewItem(label: 'Per Hari', value: perDay),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviewItem extends StatelessWidget {
  final String label;
  final double value;

  const _PreviewItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 10),
        ),
        const SizedBox(height: 2),
        Text(
          CurrencyFormatter.formatCompact(value),
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 13,
                color: AppColors.income,
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

// ============================================================
// _QuickAmountButtons
// ============================================================

class _QuickAmountButtons extends StatelessWidget {
  final void Function(int amount) onSelect;

  const _QuickAmountButtons({required this.onSelect});

  static const _quickAmounts = [
    (100000, '100rb'),
    (500000, '500rb'),
    (1000000, '1jt'),
    (2000000, '2jt'),
    (5000000, '5jt'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Nominal Cepat',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _quickAmounts.map((item) {
            final (amount, label) = item;
            return _QuickAmountChip(
              label: label,
              onTap: () => onSelect(amount),
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _QuickAmountChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuickAmountChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary.withOpacity(0.2)),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }
}
