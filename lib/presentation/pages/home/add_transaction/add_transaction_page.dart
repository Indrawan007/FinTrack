import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:fintrack/presentation/cubits/category/category_state.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/widgets/custom_text_field.dart';
import 'package:fintrack/presentation/widgets/icon_mapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/entites/category_entity.dart';
import '../../../../domain/entites/transaction_entity.dart';

/// Halaman untuk menambahkan transaksi baru.
///
/// Form meliputi:
/// - Toggle tipe (Pemasukan/Pengeluaran)
/// - Input jumlah (dengan format currency)
/// - Pilih kategori
/// - Input catatan (opsional)
/// - Pilih tanggal
class AddTransactionPage extends StatefulWidget {
  const AddTransactionPage({super.key});

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  late final CategoryCubit _categoryCubit;

  TransactionType _selectedType = TransactionType.expense;
  CategoryEntity? _selectedCategory;
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _categoryCubit = sl<CategoryCubit>();
    _categoryCubit.loadCategories(type: _selectedType);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _categoryCubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _categoryCubit,
      child: Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.addTransaction),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // === 1. Toggle Tipe Transaksi ===
                _buildTypeToggle(),
                const SizedBox(height: 24),

                // === 2. Input Jumlah ===
                CustomTextField(
                  controller: _amountController,
                  label: AppStrings.amount,
                  hint: '0',
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    _ThousandsSeparatorFormatter(),
                  ],
                  prefix: const Padding(
                    padding: EdgeInsets.only(left: 12),
                    child: Text(
                      'Rp',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return AppStrings.requiredField;
                    }
                    final cleaned = value.replaceAll('.', '');
                    if (double.tryParse(cleaned) == null ||
                        double.parse(cleaned) <= 0) {
                      return AppStrings.amountMustBePositive;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),

                // === 3. Pilih Kategori ===
                _buildCategorySelector(),
                const SizedBox(height: 24),

                // === 4. Input Catatan ===
                CustomTextField(
                  controller: _noteController,
                  label: AppStrings.note,
                  hint: 'Contoh: Makan siang di kantin',
                  maxLines: 2,
                ),
                const SizedBox(height: 24),

                // === 5. Pilih Tanggal ===
                _buildDatePicker(),
                const SizedBox(height: 32),

                // === 6. Tombol Simpan ===
                ElevatedButton(
                  onPressed: _saveTransaction,
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 2),
                    child: Text(AppStrings.save),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Widget toggle untuk memilih jenis transaksi.
  Widget _buildTypeToggle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.type,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 14,
              ),
        ),
        const SizedBox(height: 8),
        Row(
          children: TransactionType.values.map((type) {
            final isSelected = type == _selectedType;
            final color = type == TransactionType.income
                ? AppColors.income
                : AppColors.expense;

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(
                  right: type == TransactionType.income ? 6 : 0,
                  left: type == TransactionType.expense ? 6 : 0,
                ),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      _selectedType = type;
                      _selectedCategory = null; // Reset kategori
                    });
                    _categoryCubit.loadCategories(type: type);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? color.withValues(alpha: 0.1) : null,
                      border: Border.all(
                        color: isSelected ? color : AppColors.darkBorder,
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        type.label,
                        style: TextStyle(
                          color:
                              isSelected ? color : AppColors.darkTextSecondary,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  /// Widget untuk memilih kategori dari daftar.
  Widget _buildCategorySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          AppStrings.category,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontSize: 14,
              ),
        ),
        const SizedBox(height: 8),
        BlocBuilder<CategoryCubit, CategoryState>(
          builder: (context, state) {
            if (state is CategoryLoading) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is CategoryLoaded) {
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: state.categories.map((category) {
                  final isSelected = _selectedCategory?.id == category.id;
                  final color = _selectedType == TransactionType.income
                      ? AppColors.income
                      : AppColors.expense;

                  return InkWell(
                    onTap: () => setState(() => _selectedCategory = category),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? color.withValues(alpha: 0.1) : null,
                        border: Border.all(
                          color: isSelected ? color : AppColors.darkBorder,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            IconMapper.getIcon(category.icon),
                            size: 18,
                            color: isSelected
                                ? color
                                : AppColors.darkTextSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            category.name,
                            style: TextStyle(
                              color: isSelected
                                  ? color
                                  : AppColors.darkTextSecondary,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            }

            return const Text('Gagal memuat kategori');
          },
        ),
      ],
    );
  }

  /// Widget untuk memilih tanggal transaksi.
  Widget _buildDatePicker() {
    return CustomTextField(
      label: AppStrings.date,
      hint: DateFormatter.formatFull(_selectedDate),
      readOnly: true,
      suffix: const Icon(Icons.calendar_today_rounded, size: 20),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: _selectedDate,
          firstDate: DateTime(2020),
          lastDate: DateTime.now(),
          locale: const Locale('id', 'ID'),
        );
        if (picked != null) {
          setState(() => _selectedDate = picked);
        }
      },
    );
  }

  /// Menyimpan transaksi ke database.
  void _saveTransaction() {
    // Validasi form
    if (!_formKey.currentState!.validate()) return;

    // Validasi kategori
    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih kategori terlebih dahulu'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Parse amount
    final amountStr = _amountController.text.replaceAll('.', '');
    final amount = double.parse(amountStr);

    // Buat entity
    final transaction = TransactionEntity(
      id: const Uuid().v4(),
      amount: amount,
      type: _selectedType,
      categoryId: _selectedCategory!.id,
      categoryName: _selectedCategory!.name,
      categoryIcon: _selectedCategory!.icon,
      note: _noteController.text.trim(),
      date: _selectedDate,
      createdAt: DateTime.now(),
    );

    // Simpan via cubit dari parent
    sl<TransactionCubit>().addNewTransaction(transaction);

    // Kembali ke halaman sebelumnya
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(AppStrings.transactionAdded),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop(true);
  }
}

/// Formatter untuk menambahkan separator ribuan (titik).
///
/// Input: "1500000" → Display: "1.500.000"
class _ThousandsSeparatorFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;

    final cleaned = newValue.text.replaceAll('.', '');
    final number = int.tryParse(cleaned);
    if (number == null) return oldValue;

    final formatted = _formatWithDots(cleaned);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  String _formatWithDots(String value) {
    final buffer = StringBuffer();
    final length = value.length;

    for (int i = 0; i < length; i++) {
      buffer.write(value[i]);
      final remaining = length - 1 - i;
      if (remaining > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
    }

    return buffer.toString();
  }
}
