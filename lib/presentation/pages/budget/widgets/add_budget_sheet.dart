import 'dart:async';

import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:fintrack/presentation/cubits/budget/budget_cubit.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../domain/entities/budget_entity.dart';
import '../../../../domain/entities/category_entity.dart';
import 'budget_form_fields.dart';
import 'budget_preview.dart';

// ============================================================
// AddBudgetSheet
// ============================================================

class AddBudgetSheet extends StatefulWidget {
  final BudgetEntity? existingBudget;

  const AddBudgetSheet({this.existingBudget});

  @override
  State<AddBudgetSheet> createState() => _AddBudgetSheetState();
}

class _AddBudgetSheetState extends State<AddBudgetSheet> {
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

  int get _parsedAmount {
    final cleaned = _amountController.text.replaceAll('.', '');
    return int.tryParse(cleaned) ?? 0;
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
                          SectionLabel(text: AppStrings.budgetCategoryLabel),
                          const SizedBox(height: 10),
                          CategoryGrid(
                            selectedCategory: _selectedCategory,
                            onSelect: (cat) =>
                                setState(() => _selectedCategory = cat),
                          ),
                          const SizedBox(height: 20),
                        ] else ...[
                          CategoryInfoCard(
                            categoryName:
                                widget.existingBudget!.categoryName ?? '',
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Amount
                        SectionLabel(text: AppStrings.budgetLimitLabel),
                        const SizedBox(height: 10),
                        AmountInput(controller: _amountController),

                        // Date Range
                        const SizedBox(height: 20),
                        SectionLabel(text: AppStrings.budgetRangeLabel),
                        const SizedBox(height: 10),
                        DateRangePicker(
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
                        QuickRangePresets(onSelect: (start, end) {
                          setState(() {
                            _startDate = start;
                            _endDate = end;
                          });
                        }),

                        // Preview
                        if (_parsedAmount > 0) ...[
                          const SizedBox(height: 16),
                          BudgetPreview(
                            amount: _parsedAmount,
                            startDate: _startDate,
                            endDate: _endDate,
                          ),
                        ],

                        const SizedBox(height: 16),
                        QuickAmountButtons(onSelect: (amount) {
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
              color: AppColors.primary.withValues(alpha: 0.1),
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
                  _isEditing ? AppStrings.editBudget : AppStrings.addBudget,
                  style: theme.textTheme.titleLarge?.copyWith(fontSize: 18),
                ),
                Text(
                  _isEditing
                      ? AppStrings.editBudgetSub
                      : AppStrings.addBudgetSub,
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
                child: const Text(AppStrings.cancel),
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
                label: Text(_isEditing ? AppStrings.updateAction : AppStrings.save),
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

  Future<void> _saveBudget() async {
    if (!_formKey.currentState!.validate()) return;

    if (!_isEditing && _selectedCategory == null) {
      _showMessage(AppStrings.selectCategoryFirst);
      return;
    }

    if (_endDate.isBefore(_startDate)) {
      _showMessage(AppStrings.invalidDateRange);
      return;
    }

    // Pembuatan BudgetEntity (termasuk ID) ada di ManageBudget lewat
    // BudgetCubit — halaman hanya mengirim data yang diisi user.
    final saved = await context.read<BudgetCubit>().submitBudget(
          existing: widget.existingBudget,
          category: _selectedCategory,
          limitAmount: _parsedAmount,
          startDate: _startDate,
          endDate: _endDate,
        );

    if (!mounted) return;

    if (!saved) {
      _showMessage(AppStrings.budgetSaveFailed);
      return;
    }

    // Notifikasi baru relevan setelah ada anggaran: minta izin di sini
    // (sekali saja), bukan di startup.
    unawaited(sl<NotificationService>().requestPermissionOnce());

    Navigator.pop(context);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
