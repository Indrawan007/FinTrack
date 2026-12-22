import 'dart:async';

import 'package:fintrack/core/constants/app_colors.dart';
import 'package:fintrack/core/constants/app_enums.dart';
import 'package:fintrack/core/constants/app_strings.dart';
import 'package:fintrack/core/di/injection.dart';
import 'package:fintrack/core/utils/currency_formatter.dart';
import 'package:fintrack/core/utils/thousands_separator_formatter.dart';
import 'package:fintrack/presentation/cubits/category/category_cubit.dart';
import 'package:fintrack/presentation/cubits/category/category_state.dart';
import 'package:fintrack/presentation/cubits/transaction/transaction_cubit.dart';
import 'package:fintrack/presentation/widgets/custom_text_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../../../domain/entities/category_entity.dart';
import '../../../../domain/entities/transaction_entity.dart';
import 'widgets/transaction_amount_field.dart';
import 'widgets/transaction_category_selector.dart';
import 'widgets/transaction_date_picker.dart';
import 'widgets/transaction_type_toggle.dart';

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

  /// Penjaga double-tap: selama penyimpanan berjalan, ketukan berikutnya
  /// diabaikan supaya transaksi tidak tersimpan dua kali.
  bool _isSaving = false;

  DateTime _selectedDate = DateTime.now();

  /// Dipakai mode edit: pilih otomatis kategori yang sedang terpasang
  /// begitu daftar kategori selesai dimuat.
  StreamSubscription<CategoryState>? _categorySubscription;

  @override
  void initState() {
    super.initState();

    // Buat cubit lokal untuk halaman ini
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

    final match = state.categories.where((cat) => cat.id == initial.categoryId);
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
      _selectedCategory = null; // Reset kategori saat tipe berubah
    });

    // Muat ulang kategori sesuai tipe baru
    _categoryCubit.loadCategories(type: newType);
  }

  Future<void> _saveTransaction() async {
    if (_isSaving) return;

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
    setState(() => _isSaving = true);

    final saved = initial == null
        ? await _transactionCubit.addNewTransaction(transaction)
        : await _transactionCubit.editTransaction(transaction);

    if (!mounted) return;

    if (!saved) {
      setState(() => _isSaving = false);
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
                TransactionTypeToggle(
                  selected: _selectedType,
                  onChanged: _onTypeChanged,
                ),
                const SizedBox(height: 24),

                // ═══ 2. Input Jumlah ═══
                TransactionAmountField(controller: _amountController),
                const SizedBox(height: 24),

                // ═══ 3. Pilih Kategori ═══
                TransactionCategorySelector(
                  selectedType: _selectedType,
                  selectedCategoryId: _selectedCategory?.id,
                  onSelected: (category) =>
                      setState(() => _selectedCategory = category),
                ),
                const SizedBox(height: 24),

                // ═══ 4. Input Catatan ═══
                CustomTextField(
                  controller: _noteController,
                  label: AppStrings.note,
                  hint: AppStrings.noteHint,
                  maxLines: 2,
                ),
                const SizedBox(height: 24),

                // ═══ 5. Pilih Tanggal ═══
                TransactionDatePicker(
                  date: _selectedDate,
                  onChanged: (picked) => setState(() => _selectedDate = picked),
                ),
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
