import 'dart:async';

import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/core/utils/date_formatter.dart';
import 'package:fintrack/core/utils/thousands_separator_formatter.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:fintrack/presentation/cubits/category/category_state.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/widgets/custom_text_field.dart';
import 'package:fintrack/presentation/widgets/icon_mapper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/entities/category_entity.dart';
import '../../../../domain/entities/transaction_entity.dart';

/// Halaman tambah **atau** edit transaksi.
///
/// Fitur:
/// - Toggle tipe (Pemasukan/Pengeluaran)
/// - Kategori otomatis difilter sesuai tipe
/// - Auto format currency saat input
/// - Pilih tanggal transaksi
///
/// Bila [initial] diisi, halaman berjalan dalam mode edit: semua field
/// diisi dari transaksi tersebut dan penyimpanan memanggil `updateTransaction`
/// (bukan insert), sehingga `id` dan `createdAt` tetap.
class AddTransactionPage extends StatefulWidget {
  /// Transaksi yang akan diubah; `null` berarti mode tambah.
  final TransactionEntity? initial;

  const AddTransactionPage({super.key, this.initial});

  /// `true` bila halaman dipakai untuk mengubah transaksi.
  bool get isEditing => initial != null;

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  /// Cubit milik halaman ini (DI memakai registerFactory), jadi filter
  /// kategori di sini tidak mengganggu halaman lain. Wajib ditutup
  /// di [dispose].
  late final CategoryCubit _categoryCubit;
  late final TransactionCubit _transactionCubit;

  TransactionType _selectedType = TransactionType.expense;
  CategoryEntity? _selectedCategory;
  DateTime _selectedDate = DateTime.now();

  /// Dipakai mode edit: pilih otomatis kategori yang sedang terpasang
  /// begitu daftar kategori selesai dimuat.
  StreamSubscription<CategoryState>? _categorySubscription;

  @override
  void initState() {
    super.initState();

    // ✅ Buat cubit lokal untuk halaman ini
    _categoryCubit = sl<CategoryCubit>();
    _transactionCubit = sl<TransactionCubit>();

    final initial = widget.initial;
    if (initial != null) {
      _selectedType = initial.type;
      _selectedDate = initial.date;
      _amountController.text = ThousandsSeparatorFormatter.format(
        initial.amount,
      );
      _noteController.text = initial.note;
    }

    _categorySubscription = _categoryCubit.stream.listen(
      _onCategoryStateChanged,
    );

    // Load kategori awal sesuai tipe transaksi
    _categoryCubit.loadCategories(type: _selectedType);
  }

  /// Pilih kategori awal saat mode edit.
  ///
  /// Sengaja lewat stream (bukan `await` di [initState]) supaya tidak
  /// memanggil `setState` sebelum frame pertama.
  void _onCategoryStateChanged(CategoryState state) {
    final initial = widget.initial;
    if (initial == null) return;
    if (_selectedCategory != null) return;
    if (state is! CategoryLoaded) return;

    final match =
        state.categories.where((cat) => cat.id == initial.categoryId);
    if (match.isEmpty) return;

    if (mounted) {
      setState(() => _selectedCategory = match.first);
    }
  }

  @override
  void dispose() {
    _categorySubscription?.cancel();
    _amountController.dispose();
    _noteController.dispose();
    _categoryCubit.close();
    _transactionCubit.close();
    super.dispose();
  }

  // ============================================================
  // ACTIONS
  // ============================================================

  /// Handler saat user switch tipe transaksi.
  ///
  /// PENTING:
  /// 1. Update selectedType
  /// 2. **Reset selectedCategory** (biar tidak pakai kategori tipe lama)
  /// 3. **Reload kategori** dengan filter tipe baru
  void _onTypeChanged(TransactionType newType) {
    if (newType == _selectedType) return;

    setState(() {
      _selectedType = newType;
      _selectedCategory = null; // ✅ Reset kategori
    });

    // ✅ Force reload kategori dengan tipe baru
    _categoryCubit.loadCategories(type: newType);
  }

  Future<void> _saveTransaction() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCategory == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.selectCategoryFirst),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Parse amount dari format ribuan
    final amount = CurrencyFormatter.parse(_amountController.text);

    final initial = widget.initial;
    final transaction = TransactionEntity(
      // Mode edit mempertahankan id & createdAt agar baris yang sama
      // benar-benar diperbarui, bukan digandakan.
      id: initial?.id ?? const Uuid().v4(),
      amount: amount,
      type: _selectedType,
      categoryId: _selectedCategory!.id,
      categoryName: _selectedCategory!.name,
      categoryIcon: _selectedCategory!.icon,
      note: _noteController.text.trim(),
      date: _selectedDate,
      createdAt: initial?.createdAt ?? DateTime.now(),
    );

    // Simpan lewat cubit halaman ini. Setelah tersimpan, cubit
    // mem-broadcast event sehingga Beranda/Riwayat/Ringkasan/Anggaran
    // ikut memuat ulang datanya.
    //
    // Di-await supaya halaman tidak di-pop (dan cubit tidak ditutup)
    // sebelum proses simpan selesai.
    final saved = initial == null
        ? await _transactionCubit.addNewTransaction(transaction)
        : await _transactionCubit.editTransaction(transaction);

    if (!mounted) return;

    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(AppStrings.transactionSaveFailed),
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.expense,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          initial == null
              ? AppStrings.transactionAdded
              : AppStrings.transactionUpdated,
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.income,
      ),
    );

    Navigator.of(context).pop(true);
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _categoryCubit,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.isEditing
                ? AppStrings.editTransaction
                : AppStrings.addTransaction,
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // ═══ 1. Toggle Tipe ═══
                _buildTypeToggle(),
                const SizedBox(height: 24),

                // ═══ 2. Input Jumlah ═══
                _buildAmountField(),
                const SizedBox(height: 24),

                // ═══ 3. Pilih Kategori ═══
                _buildCategorySelector(),
                const SizedBox(height: 24),

                // ═══ 4. Input Catatan ═══
                CustomTextField(
                  controller: _noteController,
                  label: AppStrings.note,
                  hint: 'Contoh: Makan siang di kantin',
                  maxLines: 2,
                ),
                const SizedBox(height: 24),

                // ═══ 5. Pilih Tanggal ═══
                _buildDatePicker(),
                const SizedBox(height: 32),

                // ═══ 6. Tombol Simpan ═══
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

  // ============================================================
  // WIDGET BUILDERS
  // ============================================================

  /// Toggle Pemasukan / Pengeluaran.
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
                  onTap: () => _onTypeChanged(type),
                  borderRadius: BorderRadius.circular(12),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: isSelected ? color.withOpacity(0.1) : null,
                      border: Border.all(
                        color: isSelected ? color : AppColors.lightBorder,
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            type == TransactionType.income
                                ? Icons.arrow_downward_rounded
                                : Icons.arrow_upward_rounded,
                            color: isSelected
                                ? color
                                : Theme.of(context).iconTheme.color,
                            size: 16,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            type.label,
                            style: TextStyle(
                              color: isSelected
                                  ? color
                                  : Theme.of(context)
                                      .textTheme
                                      .bodyLarge
                                      ?.color,
                              fontWeight: isSelected
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                            ),
                          ),
                        ],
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

  /// Input field jumlah dengan auto format ribuan.
  Widget _buildAmountField() {
    return CustomTextField(
      controller: _amountController,
      label: AppStrings.amount,
      hint: '0',
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        const ThousandsSeparatorFormatter(),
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
        if (CurrencyFormatter.parse(value) <= 0) {
          return AppStrings.amountMustBePositive;
        }
        return null;
      },
    );
  }

  /// ✅ Selector kategori yang REACTIVE terhadap perubahan tipe.
  ///
  /// Menggunakan BlocBuilder dengan `buildWhen` untuk memastikan
  /// rebuild terjadi setiap kali cubit emit state baru.
  Widget _buildCategorySelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Label dengan indikator tipe
        Row(
          children: [
            Text(
              AppStrings.category,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontSize: 14,
                  ),
            ),
            const SizedBox(width: 8),
            // ✅ Badge menunjukkan filter aktif
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 2,
              ),
              decoration: BoxDecoration(
                color: (_selectedType == TransactionType.income
                        ? AppColors.income
                        : AppColors.expense)
                    .withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _selectedType.label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: _selectedType == TransactionType.income
                      ? AppColors.income
                      : AppColors.expense,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // ✅ FIX: BlocBuilder dengan key agar rebuild saat tipe berubah
        BlocBuilder<CategoryCubit, CategoryState>(
          // ✅ Force rebuild saat state berubah
          buildWhen: (previous, current) => true,
          builder: (context, state) {
            return _buildCategoryContent(state);
          },
        ),
      ],
    );
  }

  /// Membangun konten kategori berdasarkan state cubit.
  Widget _buildCategoryContent(CategoryState state) {
    // Loading
    if (state is CategoryLoading) {
      return Container(
        padding: const EdgeInsets.all(24),
        alignment: Alignment.center,
        child: const CircularProgressIndicator(),
      );
    }

    // Loaded
    if (state is CategoryLoaded) {
      // ✅ FIX: Filter lagi di UI untuk memastikan hanya kategori sesuai tipe
      // (double safety, meskipun cubit sudah filter)
      final filteredCategories =
          state.categories.where((cat) => cat.type == _selectedType).toList();

      if (filteredCategories.isEmpty) {
        return _buildEmptyCategoryState();
      }

      final activeColor = _selectedType == TransactionType.income
          ? AppColors.income
          : AppColors.expense;

      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: filteredCategories.map((category) {
          final isSelected = _selectedCategory?.id == category.id;

          return _CategoryChip(
            category: category,
            isSelected: isSelected,
            activeColor: activeColor,
            onTap: () => setState(() => _selectedCategory = category),
          );
        }).toList(),
      );
    }

    // Error
    if (state is CategoryError) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.expense.withOpacity(0.1),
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
                'Gagal memuat kategori: ${state.message}',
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

  Widget _buildEmptyCategoryState() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.1),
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
              'Belum ada kategori ${_selectedType.label.toLowerCase()}. '
              'Tambahkan di menu Kategori terlebih dahulu.',
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  /// Date picker untuk pilih tanggal transaksi.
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
}

// ============================================================
// _CategoryChip - Chip Kategori
// ============================================================

/// Chip untuk satu item kategori.
///
/// Dibuat sebagai widget terpisah agar bisa reusable
/// dan mudah di-test.
class _CategoryChip extends StatelessWidget {
  final CategoryEntity category;
  final bool isSelected;
  final Color activeColor;
  final VoidCallback onTap;

  const _CategoryChip({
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
                ? activeColor.withOpacity(0.12)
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

// ============================================================
// openTransactionEditor
// ============================================================

/// Membuka halaman transaksi: mode tambah (`initial == null`) atau edit.
///
/// Return `true` bila transaksi tersimpan, sehingga pemanggil bisa
/// menampilkan pesan atau mengabaikan hasilnya.
Future<bool?> openTransactionEditor(
  BuildContext context, {
  TransactionEntity? initial,
}) {
  return Navigator.of(context).push<bool>(
    MaterialPageRoute(builder: (_) => AddTransactionPage(initial: initial)),
  );
}
