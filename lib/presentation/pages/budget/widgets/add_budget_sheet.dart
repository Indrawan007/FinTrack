import 'dart:async';

import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/services/notification_service.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/core/utils/thousands_separator_formatter.dart';
import 'package:fintrack/presentation/cubits/budget/budget_cubit.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../domain/entities/budget_entity.dart';
import '../../../../domain/entities/category_entity.dart';
import 'budget_form_fields.dart';
import 'budget_preview.dart';
import 'budget_sheet_chrome.dart';

/// Bottom sheet tambah/edit anggaran.
///
/// Chrome (handle bar, header, tombol aksi) ada di `budget_sheet_chrome.dart`,
/// field form di `budget_form_fields.dart`, pratinjau di `budget_preview.dart`.
/// File ini fokus pada state form dan proses simpan.
class AddBudgetSheet extends StatefulWidget {
  final BudgetEntity? existingBudget;

  const AddBudgetSheet({super.key, this.existingBudget});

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

  /// Penjaga double-tap: ketukan kedua saat menyimpan diabaikan.
  bool _isSaving = false;

  bool get _isEditing => widget.existingBudget != null;

  @override
  void initState() {
    super.initState();
    _categoryCubit = sl<CategoryCubit>();
    _categoryCubit.loadCategories(type: TransactionType.expense);

    if (_isEditing) {
      final b = widget.existingBudget!;
      _amountController.text = ThousandsSeparatorFormatter.format(
        b.limitAmount,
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

  int get _parsedAmount => CurrencyFormatter.parse(_amountController.text);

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
              BudgetSheetHandleBar(isDark: isDark),
              BudgetSheetHeader(
                isEditing: _isEditing,
                onClose: () => Navigator.pop(context),
              ),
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
                          const SectionLabel(
                              text: AppStrings.budgetCategoryLabel),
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
                        const SectionLabel(text: AppStrings.budgetLimitLabel),
                        const SizedBox(height: 10),
                        AmountInput(controller: _amountController),

                        // Date Range
                        const SizedBox(height: 20),
                        const SectionLabel(text: AppStrings.budgetRangeLabel),
                        const SizedBox(height: 10),
                        DateRangePicker(
                          startDate: _startDate,
                          endDate: _endDate,
                          onChanged: _updateRange,
                        ),

                        const SizedBox(height: 12),
                        QuickRangePresets(onSelect: _updateRange),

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
                        QuickAmountButtons(
                          onSelect: (amount) => _amountController.text =
                              ThousandsSeparatorFormatter.format(amount),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              BudgetSheetBottomActions(
                isEditing: _isEditing,
                isDark: isDark,
                onCancel: () => Navigator.pop(context),
                onSave: _saveBudget,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _updateRange(DateTime start, DateTime end) {
    setState(() {
      _startDate = start;
      _endDate = end;
    });
  }

  Future<void> _saveBudget() async {
    if (_isSaving) return;

    // Validasi form tetap dijalankan lebih dulu agar pesan error nominal
    // muncul di bawah field, tapi hasilnya tidak langsung `return`: kategori
    // bukan field form, jadi tanpa snackbar user tidak tahu apa yang kurang
    // ketika menekan Simpan dengan form masih kosong.
    final isFormValid = _formKey.currentState!.validate();

    if (!_isEditing && _selectedCategory == null) {
      _showMessage(AppStrings.selectCategoryFirst);
      return;
    }

    if (_endDate.isBefore(_startDate)) {
      _showMessage(AppStrings.invalidDateRange);
      return;
    }

    if (!isFormValid) return;

    // Pembuatan BudgetEntity (termasuk ID) ada di ManageBudget lewat
    // BudgetCubit — halaman hanya mengirim data yang diisi user.
    setState(() => _isSaving = true);

    final saved = await context.read<BudgetCubit>().submitBudget(
          existing: widget.existingBudget,
          category: _selectedCategory,
          limitAmount: _parsedAmount,
          startDate: _startDate,
          endDate: _endDate,
        );

    if (!mounted) return;

    if (!saved) {
      setState(() => _isSaving = false);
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
