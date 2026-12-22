# TODO & Known Issues — FinTrack

Checklist perbaikan yang sudah diverifikasi langsung di kode.
Urutan: P0 (risiko data/bug terlihat) → P3 (polish).
Centang dengan `[x]` saat selesai; tulis tanggal di akhir baris.

## P0 — risiko data / bug yang terlihat user

- [x] **Status bar selalu ikon gelap.** Di dark mode ikon tidak terbaca.
      `AnnotatedRegion` dibuat di `MaterialApp.builder` mengikuti `Theme.brightness`.
      (`lib/app.dart`, `lib/main.dart`) — 2026-12-21
- [x] **Restore hanya validasi 6 byte header SQLite.** Tambah cek
      `PRAGMA integrity_check` + `user_version` + daftar tabel wajib sebelum
      menimpa database. (`lib/core/services/backup_service.dart`) — 2026-12-21
- [x] **Restore menimpa file DB saat handle masih terbuka.** `AppDatabase.close()`
      di-inject ke `BackupService` dan dipanggil sebelum copy.
      (`lib/core/di/injection.dart`, `backup_service.dart`) — 2026-12-21
- [x] **Migrasi v3 gagal → `DROP TABLE budgets`** (data anggaran hilang).
      Sekarang isi tabel v2 dibaca ke memori lalu tabelnya di-rename ke
      `budgets_migrasi_gagal` **sebelum** disalin ke tabel v3; cadangan baru
      dihapus setelah migrasi benar-benar sukses. Sebelumnya `DROP` terjadi
      lebih dulu, sehingga blok `catch` hanya bisa menyelamatkan tabel kosong
      hasil salinan setengah jadi — sudah dibetulkan bersama test-nya.
      (`lib/data/database/migrations/budgets_v3_migration.dart`) — 2026-12-21
- [x] **Uang disimpan sebagai `double`.** Sekarang seluruh nominal uang adalah
      `int` (rupiah utuh): `TransactionEntity.amount`, `BudgetEntity.limitAmount`/
      `spentAmount`, `TransactionTotals`, `TrendPoint`, `TransactionPage`,
      `FinancialSummary`. Skema v4 memakai kolom `INTEGER` dan migrasi
      `_migrateMoneyToInteger` membangun ulang tabel dengan `ROUND()`, menyimpan
      tabel lama sebagai `transactions_v3`/`budgets_v3`, serta memeriksa tipe
      kolom agar idempoten. Chart/Excel tetap `double` lewat konversi di batas
      presentasi. (`app_database.dart`, entity, model, DAO, `export_service.dart`)
      — 2026-12-21
- [x] **Edit transaksi belum ada UI** padahal `updateTransaction` + `AppStrings.editTransaction`
      sudah tersedia. Sekarang `AddTransactionPage(initial: ...)` berjalan sebagai
      mode edit (field terisi, `id`/`createdAt` dipertahankan), dibuka dengan
      mengetuk kartu di Beranda/Riwayat lewat `openTransactionEditor`. Usecase
      baru `UpdateTransaction`, cubit `editTransaction()` meng-emit
      `DataChangeType.transactionUpdated`. — 2026-12-21
- [x] **Tidak ada global error handler.** `FlutterError.onError` (framework) dan
      `PlatformDispatcher.instance.onError` (async) kini meneruskan ke `AppLogger`
      lalu memanggil handler bawaan. (`lib/main.dart`) — 2026-12-21
- [x] **15 `catch (e)` tanpa stack trace.** Semua menjadi `catch (e, stackTrace)`
      dan dicatat lewat `AppLogger.error` di `BudgetCubit`, `CategoryCubit`,
      `SummaryCubit`, `TrendCubit`, `BackupService`, dan `SettingsPage`;
      sebelumnya kegagalan ini senyap di release. — 2026-12-21

## P1 — performa

- [x] **Trend N+1.** `GetTrend` dulu 2 query per titik (yearly = 24 query).
      Sekarang 1 query agregasi `GROUP BY` (`getTotalsByDay` / `getTotalsByMonth`)
      lalu bucket dijumlahkan di memori.
      (`transaction_dao.dart`, `transaction_repository_impl.dart`, `get_trend.dart`;
      test: `test/domain/usecases/get_trend_test.dart`) — 2026-12-21
- [x] **Usage anggaran N+1.** Dulu 1 query per budget. Sekarang 1 query
      `getExpenseByCategoryPerDay` untuk rentang gabungan, lalu tiap budget
      memfilter rentangnya di memori. (`manage_budget.dart`) — 2026-12-21
- [x] **Semua tab dimuat saat startup.** `IndexedStack` membangun 5 halaman sekaligus.
      Sekarang tab dibangun saat pertama kali dibuka (`_visitedTabs`), state tetap
      hidup setelahnya. (`lib/presentation/pages/home/home_page.dart`) — 2026-12-21
- [x] **`GetSummary` masih 3 query paralel** (`getTotalIncome`,
      `getTotalExpense`, `getExpenseByCategory`). Sekarang satu query
      `getTotalsByCategory` (SUM per kategori dipisah income/expense); total
      dijumlahkan di usecase. `getExpenseByCategory` dihapus.
      (test: `test/domain/usecases/get_summary_test.dart`) — 2026-12-21
- [x] **Riwayat tanpa paginasi.** `getAll`/repository/usecase kini menerima
      `limit`/`offset`; `GetTransactions` mengembalikan `TransactionPage`
      (transaksi + total rentang + `hasMore`) dan cubit punya `loadMore()`.
      Riwayat memuat 20 baris per halaman dengan infinite scroll.
      (`transaction_dao.dart`, `get_transaction.dart`, `transaction_cubit.dart`,
      `history_page.dart`; test: `get_transaction_test.dart`,
      `transaction_cubit_test.dart`) — 2026-12-21
- [x] **`BudgetNotifierService` menghitung ulang semua budget** tiap perubahan transaksi;
      agregasi sudah satu query (`getExpenseByCategoryPerDay`), dan kini
      pengecekan di-debounce 300 ms dengan satu `Timer` — beberapa perubahan
      beruntun hanya memicu satu pengecekan. (`budget_notifier_service.dart`)
      — 2026-12-21

## P2 — struktur & kualitas kode

- [x] **Pecah `export_service.dart` (766 baris)** → pdf / excel / share.
      Sekarang `export_service.dart` (99 baris) hanya menyimpan file sementara
      + share; tata letak pindah ke `core/services/export/pdf_report_builder.dart`
      dan `excel_report_builder.dart`. — 2026-12-21
- [x] **Pecah `analytics_page.dart` (706 baris)** → tab widgets.
      Halaman kini 108 baris (page + `TabController` + cubit); tab pindah ke
      `pages/analytics/widgets/`: `trend_tab`, `comparison_tab`,
      `distribution_tab`, `date_range_filter`, `chart_legend`,
      `trend_summary_cards`, `period_summary_table`, `category_detail_list`.
      Sekalian `List<dynamic> points` → `List<TrendPoint>` (tanpa cast `as int`
      / `as DateTime`) dan widget publik diberi `const ...({super.key})`.
      — 2026-12-21
- [x] **Pecah `budget_form_fields.dart` (641 baris, 11 kelas)** →
      `section_label`, `category_selector` (grid/tile/kartu info),
      `amount_input`, `date_range_picker`, `quick_range_presets`,
      `quick_amount_buttons`. `budget_form_fields.dart` kini barrel
      `export` saja (23 baris), jadi `add_budget_sheet` tidak berubah. — 2026-12-21
- [x] **Pecah `add_transaction_page.dart` (592 baris)** → widget form per bagian.
      Halaman kini 304 baris (state editor + simpan); form dipecah ke
      `pages/home/add_transaction/widgets/`: `transaction_type_toggle`,
      `transaction_amount_field`, `transaction_category_selector`,
      `transaction_date_picker` (plus `category_chip` yang sudah ada).
      Dua teks hardcode pindah ke `AppStrings.categoryLoadFailed()` dan
      `AppStrings.noCategoryForType()`. — 2026-12-21
- [x] **String hardcode** → `AppStrings`: `settings_page.dart` (31), `analytics_page.dart` (23),
      `add_budget_sheet` (9), `budget_form_fields` (8), `budget_card` (6).
      Semua teks UI kini lewat `AppStrings` (termasuk helper untuk kalimat
      berinterpolasi seperti `budgetUsedPercent`, `budgetDaysLeft`,
      `durationDays`, `weekNumber`). Sisa literal hanya yang teknis: pesan
      log, nama channel logger, simbol `Rp`, locale `id_ID`, dan data nominal
      cepat. — 2026-12-21
- [x] **`Validator` pakai teks sendiri**, bukan `AppStrings` (dua sumber teks).
      Semua pesan kini dari `AppStrings` (ditambah `amountRequired`,
      `amountTooLarge`, `nameRequired`, `nameMinLength`, `nameMaxLength`,
      `noteMaxLength`). — 2026-12-21
- [x] **Dead code**: `AppSnackbar` dihapus (0 pemakai). — 2026-12-21
- [x] **Dead code lain**: `getBudgetsInRange` (+ `BudgetDao.getByDateRange`),
      `getTransactionById` (+ `TransactionDao.getById`),
      `NotificationService.scheduleDailyReminder`/`cancelDailyReminder`,
      `AppStrings.navCategory`, `appTagline` dihapus.
      Jalur tulis kategori (`CategoryCubit.addCategory/deleteCategory` →
      `ManageCategory` → repository) **sengaja dipertahankan** sebagai
      kapabilitas domain untuk layar "Kelola Kategori" nanti.
      (`CurrencyFormatter.parse` kini dipakai halaman transaksi;
      `updateTransaction` dipakai fitur edit.) — 2026-12-21
- [x] **`_ThousandsSeparatorFormatter` diduplikasi** di `add_transaction_page.dart`
      dan `budget_form_fields.dart`. Sekarang satu util
      `core/utils/thousands_separator_formatter.dart` (+ `format()` untuk prefill). — 2026-12-21
- [x] **`DataChangeType.transactionUpdated` tidak pernah di-emit.** Kini di-emit
      `TransactionCubit.editTransaction()` setelah update berhasil. — 2026-12-21
- [x] **`FinancialSummary` tanpa equality** → `SummaryLoaded.props` bandingkan identitas.
      Kini `Equatable` (map distribusi dibandingkan per entri). — 2026-12-21
- [x] **Izin notifikasi diminta di awal** tanpa konteks. Sekarang `initialize()`
      tidak meminta izin (darwin `request*Permission: false`), dan
      `NotificationService.requestPermissionOnce()` dipanggil saat user
      menyimpan anggaran pertama — hanya sekali, dicatat di
      `shared_preferences`. (`main.dart`, `notification_service.dart`,
      `add_budget_sheet.dart`) — 2026-12-21

- [x] **Pecah `home_page.dart` (636 baris)** → konten tab Beranda.
      Halaman kini 143 baris (bottom nav + cubit + tab lazy); isi Beranda pindah
      ke `pages/home/widgets/`: `home_content`, `home_header`,
      `home_summary_card`, `home_section_header`, `home_transaction_list`,
      `see_all_transactions_card`, `empty_transaction_placeholder`,
      `error_placeholder`. Widget publik memakai `const ...({super.key})`. — 2026-12-21

- [x] **Pecah `settings_page.dart` (484 baris)** → widget tampilan.
      Halaman kini 275 baris (aksi ekspor/backup/restore + snackbar); kartu dan
      header pindah ke `pages/settings/widgets/`: `settings_section_header`,
      `setting_card`, `theme_toggle_card`. Field `trailing` di kartu pengaturan
      dihapus karena selalu `null`. — 2026-12-21

- [x] **Teks hardcode di dokumen ekspor** → `core/constants/export_strings.dart`
      (`ExportStrings`), dipakai bersama PDF & Excel: judul laporan, nama kolom,
      label total, footer, dan nomor halaman. — 2026-12-21

- [x] **Pecah `app_database.dart` (481 baris)** → schema + migrasi.
      Kini 110 baris (koneksi, `_onCreate`/`_onUpgrade`, `close`,
      `deleteDatabase`); DDL pindah ke `data/database/schema.dart`
      (`DatabaseSchema.createCategoriesTable`/`createTransactionsTable`/
      `createBudgetsTableV2`/`createBudgetsTableV3`/`createIndexes`/`createAll`),
      langkah migrasi ke `data/database/migrations/`: `BudgetsV3Migration`
      (v2 → v3) dan `MoneyIntegerMigration` (v3 → v4, termasuk
      `_rebuildTransactionsAsInteger`/`_rebuildBudgetsAsInteger`). SQL tidak
      berubah, hanya dipindah; API publik `AppDatabase` tetap. — 2026-12-21

- [x] **Pecah `excel_report_builder.dart` (429 baris)** → per sheet.
      Kini 46 baris (`build()` + hapus Sheet1); isi sheet pindah ke
      `core/services/export/excel/`: `excel_transaction_sheet.dart` (155),
      `excel_summary_sheet.dart` (193), dan `excel_sheet_style.dart` (palet
      warna + `ExcelSheetStyle.set`). Warna `#FFFFFF`/`#F1F5F9` yang tadinya
      dobel sekarang satu konstanta. Tata letak sel dan teks tidak berubah.
      — 2026-12-21

- [x] **Pecah `backup_service.dart` (347 baris)** → service + validator.
      Kini 208 baris (backup, restore, tutup DB, info backup terakhir);
      `core/services/backup/backup_validator.dart` memuat 5 lapis validasi
      file + `isHealthyFile` (dipakai juga setelah copy), dan
      `backup/backup_result.dart` memuat `BackupResult` (di-`export` ulang
      dari `backup_service.dart` agar import lama tetap jalan). Dua salinan
      logika `PRAGMA integrity_check` digabung jadi satu. — 2026-12-21

- [x] **Pecah `add_budget_sheet.dart` (356 baris)** → state form + chrome.
      Kini 237 baris (state form, validasi, simpan). Handle bar, header, dan
      baris tombol bawah pindah ke `widgets/budget_sheet_chrome.dart`
      (`BudgetSheetHandleBar`, `BudgetSheetHeader`,
      `BudgetSheetBottomActions`). `_formatNumber`/`_parsedAmount` diganti
      util yang sudah ada: `ThousandsSeparatorFormatter.format` dan
      `CurrencyFormatter.parse` (sama seperti `add_transaction_page.dart`).
      — 2026-12-21

- [x] **Pecah `pdf_report_builder.dart` (339 baris)** → per bagian dokumen.
      Kini 58 baris (`build()`: font Inter + `MultiPage`); bagiannya di
      `core/services/export/pdf/`: `pdf_header_section.dart`,
      `pdf_summary_section.dart`, `pdf_transaction_table.dart`,
      `pdf_footer_section.dart`, dan `pdf_report_style.dart` (palet +
      formatter + helper `headerCell`/`dataCell`). Susunan halaman, warna,
      dan teks tidak berubah. — 2026-12-21

- [x] **Pecah `trend_line_chart.dart` (318 baris)** → data, sumbu, interaksi.
      Kini 164 baris (state `_touchedIndex`, grid, tooltip, perakitan garis);
      styling garis + tooltip ke `widgets/charts/trend_line_series.dart`, label
      sumbu ke `widgets/charts/trend_axis_titles.dart`. Komentar `✅ FIX`
      usang (menyebut API lama `tooltipColor`) dibuang. Tampilan tidak berubah.
      — 2026-12-21

- [x] **Pecah `balance_bar_chart.dart` (284 baris)** → data, sumbu, interaksi.
      Kini 138 baris (state group tersentuh, grid, tooltip, perakitan
      `BarChartData`); group/rod/tooltip ke `widgets/charts/balance_bar_series.dart`,
      label sumbu + deteksi rentang ke `widgets/charts/balance_axis_titles.dart`.
      Tampilan tidak berubah. — 2026-12-21

- [x] **Pecah `budget_card.dart` (317 baris, 4 kelas)** → satu kelas per file.
      Kini 203 baris (hanya `BudgetCard`); `CardActionMenu` + enum `CardAction`
      ke `card_action_menu.dart`, `StatusBadge` ke
      `budget_status_badge.dart`, `BudgetAlert` ke `budget_alert.dart`
      (import `budget_list_view.dart` ikut disesuaikan). Semua widget publik
      kini punya `super.key`. Tampilan tidak berubah. — 2026-12-21

- [x] **Test cubit** `CategoryCubit` dan `TrendCubit` (bloc_test): state awal,
      load (loading → loaded), filter/rentang diteruskan ke usecase, error,
      reload memakai filter terakhir, `addCategory`/`deleteCategory`, dan
      `TrendLoaded.maxValue`. Fake usecase, tanpa database. — 2026-12-21

## P3 — test, CI, packaging

- [x] **Test layer data** (DAO/SQLite) dengan `sqflite_common_ffi`.
      Dev dependency baru `sqflite_common_ffi`; `test/data/daos/` menguji
      `CategoryDao`, `TransactionDao` (filter/limit-offset/agregasi harian &
      bulanan), `BudgetDao` (arsip, expired), plus `test/data/database/
      app_database_test.dart` untuk schema v4, CHECK/foreign key, dan migrasi
      v3 → v4 (pembulatan REAL → INTEGER, backup `transactions_v3`/`budgets_v3`).
      `AppDatabase.close()`/`deleteDatabase()` kini tidak lagi membuka database
      hanya untuk menutupnya (dibutuhkan test). — 2026-12-21
- [x] **Widget test** untuk halaman utama, form tambah transaksi, dan sheet anggaran.
      `test/presentation/pages/`: `home_page_test` (daftar terbaru, empty state,
      tab dibangun saat dipilih), `add_transaction_page_test` (kategori per tipe,
      validasi nominal, simpan -> usecase), `budget_sheet_test` (kategori
      pengeluaran, validasi kategori, simpan 750rb -> `createBudget`, izin
      notifikasi diminta sekali). Semua memakai `sl` asli + fake usecase, tanpa
      database. Enam teks Beranda juga pindah ke `AppStrings`
      (`recentTransactions`, `showingRecentTransactions`, `transactionsThisMonth`,
      `seeOtherTransactions`, `seeAllHint`, `tapPlusToAdd`). -- 2026-12-21
- [x] **Test cubit** `TransactionCubit` (bloc_test): halaman pertama, `loadMore`,
      dan permintaan yang harus diabaikan. — 2026-12-21
- [x] **Test cubit** `BudgetCubit` (bloc_test): load + error, submit
      (baru/update/gagal tanpa kategori), dan delete. Fake `ManageBudget`
      dipakai supaya tidak menyentuh database. — 2026-12-21
- [x] **CI merah sejak lama** (ditemukan lewat workflow `diag`): `flutter analyze`
      gagal karena 3 error nyata — `AppLogger` tidak diimpor di migrasi v3,
      `kDebugMode` tidak diimpor di `budget_page`, dan `home_section_header`
      mengakses field `TransactionState` setelah `is` pada field widget
      (field promotion tidak berlaku → diganti switch ekspresi). Warning:
      import `timezone/timezone.dart` tak terpakai + `_showInstant` mati
      (keduanya dihapus). Saat itu sisa 0 error / 0 warning / 112 info (kini
      0/0/0), dan semua test hijau. — 2026-12-21
- [x] **Test paginasi gagal**: `get_transaction_test` mem-*stub* `offset: 0`
      padahal usecase meneruskan `offset: null` bila pemanggil tidak memberi
      offset → `MissingStubError`. Stub disamakan dengan argumen sebenarnya.
      — 2026-12-21
- [x] **Snackbar kategori tidak pernah muncul** saat form masih kosong
      (`_saveBudget` langsung `return` di validasi form). Sekarang
      `validate()` tetap dijalankan untuk error inline, pesan
      `selectCategoryFirst` tampil lebih dulu. — 2026-12-21
- [x] **CI lebih ketat**: `ci.yml` kini menjalankan `flutter analyze` tanpa
      `--no-fatal-infos`/`--no-fatal-warnings` (info = gagal) dan menambah
      langkah `dart format --output=none --set-exit-if-changed .` setelah
      seluruh file diformat (165 file, 0 berubah). — 2026-12-21
- [x] **Publikasikan coverage**: `flutter test --coverage` + ringkasan angka
      line coverage di halaman job + artifact `coverage-lcov` (7 hari).
      Angka per 2026-12-21: **95,3% baris (3758/3942)** — naik dari 94,8%
      (3738/3942), 94,0% (3707/3942), 93,2% (3675/3942), 91,9%
      (3622/3942), 90,9% (3584/3942), 88,3% (3481/3942), 88,3%
      (3483/3944), 88,3%
      (3445/3902), 88,3%
      (3440/3897), 88,2%
      (3460/3924 & 3440/3902), 87,9%
      (3433/3906), 86,8%
      (3392/3906), 84,7%, 81,1%, 73,6%, 72,4%, 55,1%, dan 46,0% sebelumnya,
      setelah
      test backup/export, widget test halaman, `NotificationService`, widget
      anggaran, kedua repository, migrasi `budgets` v3,
      `SeeAllTransactionsCard`, `BudgetSummaryDialog`, halaman anggaran, test
      model budget/transaksi, `HomeTransactionList`, dan
      `TransactionEntity.copyWith` ditambahkan.
- [x] **Ambang coverage minimum**: langkah `Gate coverage` di `ci.yml`
      memasang `MIN_COVERAGE` — 55% saat dipasang, lalu 70%, 80%, 83%, 85%,
      dan kini **95%** (angka aktual 95,3%, sisa ruang ~0,3 poin).
      Build gagal bila `lcov.info` tidak dibuat atau line coverage di bawah
      ambang. Naikkan bertahap mengikuti bertambahnya test. — 2026-12-21
- [x] **Celah coverage terbesar** ditutup: `category_repository_impl` dan
      `transaction_repository_impl` (10 + 7 kasus lewat DAO + SQLite ffi
      sungguhan, bukan fake), serta `budget_card` / `budget_list_view` /
      `EmptyBudgetState` (10 widget test: badge hampir/melewati batas, sisa
      hari vs `Berakhir`, label `Kategori` saat nama kosong, banner jumlah
      anggaran bermasalah, callback edit/hapus dari menu titik-tiga).
      — 2026-12-21
- [x] **Celah 0% terakhir ditutup** — 14 kasus baru: migrasi `budgets`
      v2→v3 (7: tabel belum ada, sudah v3, konversi month/year → rentang
      tanggal, baris tanpa month/year dilewati, index dibuat, kegagalan
      menyisakan data di `budgets_migrasi_gagal`, cadangan lama tidak
      ditimpa, idempoten), `SeeAllTransactionsCard` (3: teks & ikon, tap →
      `onTap`, tema gelap), dan `BudgetSummaryDialog` (4: satu & beberapa
      anggaran, tombol "Mengerti" menutup dialog + `onDismiss`, barrier tidak
      bisa ditutup). — 2026-12-21
- [x] **Cakupan terendah berikutnya**: `budget_page` (1,9%) dan model
      `budget_model`/`transaction_model` (50%) kini teruji — 18 kasus baru:
      halaman anggaran (loading, error, daftar kosong → sheet, satu kartu per
      anggaran, tombol tambah, hapus dengan/tanpa konfirmasi, dialog ringkasan
      untuk anggaran baru berakhir + `dismissExpiredSummary`, tombol cek
      notifikasi manual) dan model (fromMap/fromEntity/toMap/toEntity,
      default `is_archived`, nominal `double` dari SQLite, tipe teks → enum,
      note `null` → string kosong). Yang masih terendah sekarang
      `injection.dart` (2,3%). — 2026-12-21
- [x] **Cakupan terendah berikutnya ditutup** — 16 kasus baru:
      `HomeTransactionList` (10: state awal/loading tanpa `pumpAndSettle` karena
      indikator berputar terus, error + tombol coba lagi memanggil cubit,
      daftar kosong, batas `maxTransactions`, kartu "Lihat Semua" muncul/tidak
      + callback, hapus lewat geser kartu dengan & tanpa konfirmasi + snackbar,
      tema gelap) dan `TransactionEntity.copyWith` (6: kesetaraan, tiap field
      diganti satu per satu, salinan tanpa argumen, objek asal tidak berubah,
      field opsional `null`). Sisa terendah: `injection.dart` (2,3%),
      `transaction_category_selector.dart` (59,6%),
      `expense_pie_chart.dart` (60,5%), `category_selector.dart` (63,6%),
      `money_integer_migration.dart` (69,4%). — 2026-12-21
- [ ] **`injection.dart` sulit diuji** karena seluruh registrasi terjadi di
      `configureDependencies()` yang menyentuh database/plugin; cakupannya
      bisa dinaikkan lewat satu test yang memasang fake `AppDatabase`.
- [x] **15 `use_key_in_widget_constructors`**: semua widget publik di
      `pages/budget/widgets/` (`AmountInput`, `CategoryGrid`, `CategoryTile`,
      `CategoryInfoCard`, `DateRangePicker`, `DateCard`, `QuickRangePresets`,
      `PresetChip`, `QuickAmountButtons`, `QuickAmountChip`, `SectionLabel`,
      `BudgetListView`, `EmptyBudgetState`, `BudgetPreview`, `PreviewItem`)
      kini menerima `super.key`. — 2026-12-21
- [x] **Sisa 97 info analyzer → 0**: 72 `deprecated_member_use` hilang dengan
      migrasi ke `package:material_ui` (69 file import diganti, `pubspec.yaml`
      + `pubspec.lock` ikut diperbarui), 22 `prefer_const_constructors` dan 3
      `prefer_const_literals_to_create_immutables` dibereskan. — 2026-12-21
- [x] **Migrasi Material keluar dari SDK**: `app.dart` memakai
      `GlobalMaterialLocalizations.delegates` dari `material_ui`, `app_theme`
      memetakan `TextTheme` `google_fonts` lama lewat `_remapTextTheme`, dan
      `MaterialApp.builder` membungkus aplikasi dengan
      `MaterialUiCompatibilityBridge` untuk dependency yang belum migrasi
      (`google_fonts`, `fl_chart`, `flutter_slidable`). Jembatan + remap bisa
      dilepas begitu ketiganya pindah ke `material_ui`. — 2026-12-21
- [x] **Target platform mati**: `linux/`, `macos/`, `web/`, `windows/` dihapus
      (63 file) karena `sqflite`/notifikasi/share hanya jalan di mobile. Konfigurasi
      `flutter_launcher_icons` untuk web/windows/macos juga dilepas; target resmi
      kini Android + iOS. — 2026-12-21
- [x] **Font Inter runtime** (`google_fonts`): font dibundel di `assets/fonts/`
      (Inter 400/500/600/700 + italic, SIL OFL dengan lisensi disertakan),
      `google_fonts` dilepas dari dependency. Bonus: `PdfReportBuilder` kini
      memuat font PDF dari aset (bukan `PdfGoogleFonts` yang mengunduh dari
      jaringan), jadi ekspor PDF tetap memakai Inter saat offline. — 2026-12-21
- [x] **Regenerate launcher icon** (`dart run flutter_launcher_icons`): 27 file
      diperbarui — `drawable-*/ic_launcher_foreground.png` (adaptive icon),
      seluruh `AppIcon.appiconset` iOS, dan `values/colors.xml` yang ternyata
      masih `#2563EB` (sekarang `#0F172A` sesuai konfigurasi). Dijalankan lewat
      CI karena tidak ada Dart SDK lokal. — 2026-12-21
- [x] **Chart tanpa `Semantics`** → tidak terbaca screen reader. Ketiga grafik
      (trend, perbandingan, distribusi) dan pie chart di Ringkasan kini
      dibungkus `Semantics` dengan label dari `AppStrings.a11y*`. — 2026-12-21
- [x] **Nama file backup hanya tanggal** (dua backup sehari saling menimpa).
      Sekarang `FinTrack_Backup_YYYY-MM-DD_HHmm.db`. — 2026-12-21

## P4 — temuan audit lanjutan (belum dikerjakan)

Android (manifest `android/app/src/main/AndroidManifest.xml`):

- [x] **`POST_NOTIFICATIONS` tidak dideklarasikan** padahal
      `requestPermissionOnce()` memanggil `requestNotificationsPermission()`.
      Di Android 13+ notifikasi tidak muncul walau user menyetujui. Sekarang
      dideklarasikan bersama `RECEIVE_BOOT_COMPLETED`. — 2026-12-21
- [x] **Receiver notifikasi terjadwal belum ada**
      (`ScheduledNotificationReceiver`, `ScheduledNotificationBootReceiver`).
      Sudah ditambahkan di manifest. Catatan: fitur pengingat harian belum
      dibuat — belum ada `zonedSchedule` yang memakainya.
- [x] **Izin berlebih**: `READ/WRITE_EXTERNAL_STORAGE`, `READ_MEDIA_*`, dan
      `requestLegacyExternalStorage` dihapus (file picker memakai SAF, share
      memakai FileProvider). — 2026-12-21
- [x] **`applicationId` / namespace masih `com.example.fintrack`** → kini
      `app.fintrack` (Android `namespace` + `applicationId`, `MainActivity`
      dipindah ke `kotlin/app/fintrack/`, bundle ID iOS ikut disamakan).
      Signing rilis dibaca dari `android/key.properties` dengan fallback ke
      debug; template `android/key.properties.example` + instruksi keystore
      ada di README. — 2026-12-21
- [x] **Toolchain Android usang**: Gradle 8.10.2 + AGP 8.7.0 + Kotlin 2.0.21
      dinaikkan ke Gradle 9.5.0 / AGP 9.3.1 / Kotlin 2.4.20 (syarat Flutter
      3.50: Gradle minimal 9.3.1). `flutter build apk --release` sukses di CI
      dengan JDK 21. — 2026-12-21
- [x] **Plugin dengan compileSdk lama**: AGP 9 menolak modul library yang
      `compileSdk`-nya lebih rendah dari dependency-nya (kasus:
      `flutter_native_splash` 2.4.4 → android-31). Diselesaikan dengan
      menaikkan `compileSdk` semua modul Android ke 36 di
      `android/build.gradle.kts`; menaikkan plugin ke 2.4.8 tidak bisa karena
      `image ^4.5.4` → `archive ^4.x` bentrok dengan `excel` 4.0.x. — 2026-12-21
- [ ] **`isMinifyEnabled`/`isShrinkResources` masih `false`**: perlu diuji di
      device (R8 + sqflite/notifikasi/fl_chart) sebelum dinyalakan, plus
      `proguard-rules.pro` bila ada kelas yang dipangkas.
- [x] **Build APK jadi gate CI**: job `build-apk` di `ci.yml` menjalankan
      `flutter build apk --release` (JDK 21) setelah job analyze/test hijau,
      dan mengunggah `fintrack-release-apk` sebagai artifact. APK bertanda
      tangan debug — untuk uji lokal, bukan Play Store. — 2026-12-21
- [x] **Build APK gagal sesekali di CI** ("exit code 1" tanpa detail): heap
      Gradle dari template (8G) membuat runner 7 GB kehabisan memori. Turun ke
      `-Xmx4G`/metaspace 1G di `android/gradle.properties`. Tambahan: bila
      build gagal, log-nya diunggah sebagai artifact **dan** ditempel sebagai
      komentar commit (log Actions tidak bisa dibuka dari CLI di lingkungan
      ini). — 2026-12-21
- [ ] **Belum ada release build bertanda tangan asli** di CI: keystore hanya
      ada di mesin developer (`android/key.properties`). Bila nanti perlu
      build siap-store dari CI, simpan keystore + password sebagai repository
      secrets.

Teks & dead code:

- [x] **Teks UI hardcoded** dipindah ke konstanta: `summary_page`,
      `budget_list_view`, `budget_preview`, `summary_card`, `settings_page`
      (→ `AppStrings`), judul/body/nama channel notifikasi (→
      `NotificationStrings`), pesan backup/restore/validasi (→
      `BackupStrings`), subjek & teks share + error simpan Excel (→
      `ExportStrings`). — 2026-12-21
- [x] **Teks hardcoded yang masih tersisa**: pesan error di kelima cubit
      (`Gagal memuat anggaran`, `Gagal menghapus transaksi`, dst.) dan pesan
      validasi usecase (`Jumlah transaksi harus lebih dari 0`, dll.) kini
      memakai `core/constants/error_strings.dart` (`ErrorStrings`), termasuk
      helper `withDetail()` untuk log. `budget_message_generator` (30+ kalimat
      motivasi) sengaja dibiarkan karena file itu memang modul teks.
      — 2026-12-21
- [x] **Dead code**: `PreferenceService.isFirstLaunch()`/`markLaunched()` dan
      `NotificationService.checkAndNotifyBudgets()` dihapus. — 2026-12-21
- [x] **`debugPrint` di notification_service** diganti `AppLogger.debug`, dan
      `BigTextStyleInformation('')` (teks ekspansi kosong) dilepas. — 2026-12-21
- [x] **Duplikasi**: `summary_page._buildPieChart` dihapus; halaman Ringkasan
      kini memakai `ExpensePieChart` bersama (interaktif: touch highlight +
      tooltip) dengan `showLegend: false` karena daftar rincian di bawahnya
      sudah berperan sebagai legend. Ada widget test baru
      (`test/presentation/widgets/expense_pie_chart_test.dart`, 3 kasus). — 2026-12-21
- [x] **Komentar usang**: 11 komentar `✅ FIX:` diganti kalimat yang
      menjelaskan kode, dan doc chart dikoreksi (fl_chart 0.66.x sesuai
      `pubspec.yaml`, bukan ^0.69.0). — 2026-12-21

Test yang belum ada:

- [x] `BackupValidator` — 9 kasus (file valid, ekstensi, ukuran, magic
      header, file rusak, versi skema lebih baru/tanpa versi, tabel kurang)
      plus `isHealthyFile`, memakai file SQLite sementara via ffi. — 2026-12-21
- [x] `PreferenceService` (default system, simpan/baca ulang) dan
      `DataChangeNotifier` (broadcast ke banyak listener, urutan, notify
      setelah dispose). — 2026-12-21
- [x] `BudgetNotifierService` — 5 kasus: over-limit hanya sekali, warning
      80–99% dan reset saat turun di bawah 80%, kategori berbeda dinotifikasi
      terpisah, anggaran dengan `isUpcoming` dilewati. Memakai fake
      `NotificationService` + `ManageBudget` yang dipasang di `setUpAll`
      karena service ini singleton. — 2026-12-21
- [x] Widget test `ExpensePieChart` (pesan kosong, legend tampil/hidden).
      — 2026-12-21
- [x] `BackupService` — 7 kasus: database belum ada, backup sehat (nama file
      `FinTrack_Backup_YYYY-MM-DD_HHmm.db` + share dipanggil), salinan rusak
      tidak dibagikan, batal memilih file, file tidak valid tidak menimpa DB,
      restore sukses (DB ditutup lebih dulu), dan `getLastBackupInfo`.
      Folder/picker/share dibuat bisa diinjeksi lewat konstruktor. — 2026-12-21
- [x] `ExportService` + PDF/Excel: `exportToExcel`/`exportToPdf` menulis file
      dengan nama berperiode lalu memanggil share (subject/teks diverifikasi);
      `ExcelReportBuilder` diperiksa dengan membaca ulang byte (`decodeBytes`);
      `PdfReportBuilder` diperiksa header `%PDF-`/`%%EOF`, termasuk tanpa
      transaksi (sekaligus membuktikan font aset ikut terpakai). — 2026-12-21
- [x] Widget test empat halaman utama — 18 kasus baru (total 200 test):
      `summary_page` (data + persentase kategori, kosong, error),
      `history_page` (grup tanggal, kosong, error, geser kartu → konfirmasi
      hapus memanggil `removeTransaction`), `settings_page` (semua bagian
      tampil, tema gelap tersimpan `theme_mode=2`, ekspor PDF/Excel memanggil
      `ExportService` dengan ringkasan & periode, backup, restore batal dan
      restore terkonfirmasi → dialog restart), serta `analytics_page` (3 tab,
      ChoiceChip rentang, filter yearly/weekly dikirim ke cubit, tab
      perbandingan, tab distribusi memuat `ExpensePieChart`).
      `ExportService`/`BackupService` dipalsukan lewat `sl.registerSingleton`.
      Line coverage naik 55,1% → **72,4%** (2818/3893 baris). — 2026-12-21
- [x] **Gate coverage di CI**: langkah `Gate coverage` (`MIN_COVERAGE`,
      sekarang 83%) menggagalkan job Analyze & Test bila `coverage/lcov.info`
      tidak dibuat atau line coverage di bawah ambang, sekaligus menulis
      angkanya ke halaman job.
      Ambang dinaikkan bertahap mengikuti bertambahnya test. — 2026-12-21
- [x] `NotificationService` — 9 kasus memakai plugin Android palsu
      (`AndroidFlutterLocalNotificationsPlugin` tiruan yang dipasang lewat
      `FlutterLocalNotificationsPlatform.instance`): `initialize` membuat dua
      channel sekali saja, `showBudgetWarning` mendekati/melewati batas (judul,
      isi, persentase, payload deep link, rentang ID 1000-an vs 2000-an,
      importance/priority/warna), inisialisasi malas saat notifikasi pertama,
      `requestPermissionOnce` hanya bertanya sekali (penanda
      `notif_permission_asked`), izin `null` → `false`, platform non-Android
      dianggap mengizinkan, `cancel`/`cancelAll`, dan callback respons
      notifikasi. `NotificationService.resetForTesting()` ditambahkan karena
      service ini singleton sehingga status inisialisasi harus direset tiap
      kasus. — 2026-12-21
- [x] Widget `BudgetCard`/`BudgetListView`/`EmptyBudgetState` — 10 kasus,
      sekaligus memindahkan teks `"<spent> dari <limit>"` yang masih hardcode
      ke `AppStrings.budgetSpentOf`. — 2026-12-21
- [x] File yang cakupannya 0% (`budgets_v3_migration.dart`,
      `see_all_transactions_card.dart`, `budget_summary_dialog.dart`) sudah
      ditutup test; yang terendah sekarang `injection.dart` (2,1%),
      `transaction_category_selector.dart` (59,6%),
      `expense_pie_chart.dart` (60,5%). — 2026-12-21

- [x] **Test flaky** ("157 passed, 1 failed" muncul sesekali): semua file test
      database memakai `fintrack.db` yang sama padahal `flutter test` berjalan
      paralel, sehingga `deleteDatabase()` di satu file menghapus database file
      lain. Sekarang tiap isolate test memakai file sendiri lewat
      `AppDatabase.overrideDatabasePath()` (dipakai `dao_test_helper` dan
      `app_database_test`). — 2026-12-21
- [x] `BudgetNotifierService` sudah diuji lewat fake `NotificationService`
      (lihat atas), dan `NotificationService` sendiri kini diuji dengan plugin
      Android palsu (lihat atas). — 2026-12-21

## Audit mendalam (2026-12-21)

Audit ulang seluruh repo setelah rangkaian perbaikan sebelumnya ada di
`docs/AUDIT-2026-12-21.md` (25 temuan: P0 data/rilis, P1 bug & keamanan,
P2 kualitas, P3 polish, plus daftar bagian yang sudah baik). Ringkasnya:

- [x] **P0 — selesai semua (Batch 1, 2026-12-21):**
      backup kini menjalankan `PRAGMA wal_checkpoint(FULL)` sebelum menyalin
      file (callback `checkpointDatabase` dari DI); restore menghapus
      `fintrack.db-wal`/`-shm` lama sebelum menimpa; halaman Tambah Transaksi
      dan sheet Anggaran punya penjaga `_isSaving` (double-tap tidak lagi
      menyimpan dua kali); `versionCode`/`versionName` diambil dari Flutter
      Gradle plugin, bukan `local.properties`. Semua ber-test (4 kasus baru).
- [x] **P1 — dua selesai (Batch 1, 2026-12-21):** `FileProvider`
      (`android/app/src/main/res/xml/file_paths.xml`) dibatasi ke `cache-path`
      saja; detail exception tidak lagi tampil di UI (state cubit memakai
      `ErrorStrings`, `BackupStrings.backupFailed`/`restoreFailed`,
      `AppStrings.exportFailed`; detail tetap dicatat `AppLogger`).
- [x] **P1 — selesai di Batch 2 (2026-12-21):** `loadMore` memakai nomor
      generasi (hasil basi dibuang setelah reload); `reload()` memakai
      `keepCurrentData` sehingga tidak ada spinner penuh tiap perubahan data;
      pemakaian anggaran dicocokkan lewat `category_id` (`CategoryDailyExpense
      .categoryId`), bukan nama kategori. Test: 2 cubit + 2 usecase.
- [x] **P1 — selesai di Batch 6 (2026-12-21):** `allowBackup` dimatikan
      (`allowBackup="false"` + `fullBackupContent="false"` +
      `res/xml/data_extraction_rules.xml`), dan fitur pengingat setengah jadi
      **dilepas** (channel `fintrack_reminder`, string-nya, izin
      `RECEIVE_BOOT_COMPLETED`, `tz.initializeTimeZones()`). Notifikasi
      peringatan anggaran tetap jalan. Keputusan produk: pengingat harian
      tidak dibuat sekarang; catatan cara menambahkannya ada di
      `notification_service.dart`.
- [x] **P2 — dua selesai di Batch 2 (2026-12-21):** key anti-spam notifikasi
      kini dipangkas tiap kali menandai notifikasi (`_pruneOldKeys`), dan
      matematika preset tanggal memakai `addMonthsClamped` (31 Jan + 3 bulan =
      30 April). Test: `budget_notifier_service_test`, `extensions_test`,
      `budget_widgets_test`.
- [x] **P2 — selesai di Batch 3 (2026-12-21):** dead code dihapus
      (`LoadingOverlay`, `Validator` + test-nya, `BudgetEntity.timeProgress`,
      `BackupService.getLastBackupInfo` + 2 test-nya); dependency tak terpakai
      dilepas (`printing`, `cupertino_icons`, `integration_test`);
      `AppDatabase` memakai `Future` memo (`_opening`) agar dua pemanggil
      bersamaan tidak membuka dua handle, dan `onDowngrade` menolak database
      versi lebih baru tanpa menghapus data (2 test baru).
      Catatan: `pubspec.lock` belum di-regenerate dari lingkungan ini —
      jalankan `flutter pub get` sekali di mesin developer (CI sudah
      melakukannya di setiap run) agar entri transitif ikut rapi.
- [x] **P2 — selesai di Batch 4 (2026-12-21):** teks UI dipindah ke konstanta
      (`ConfirmDialog`, `DateFormatter.formatRelative`, fallback kategori
      notifikasi, judul dialog backup, label kartu transaksi) dan label
      hari/bulan chart didedup ke `ChartLabels`; komentar `✅` sisa dihapus
      (kata-kata penjelasnya dipertahankan); input nominal dibatasi 12 digit
      lewat `AppLimits` + validator `amountTooLarge`. Test: 11 kasus baru
      (`transaction_amount_field_test`, `confirm_dialog_test`,
      `date_formatter_test`, `app_limits_test`, notifier & sheet anggaran).
- [x] **P2 — selesai di Batch 5 (2026-12-21):** dokumen usang diperbarui
      (angka test/coverage, status ikon adaptive, ukuran file, catatan
      historis) dan `gradlew`/`gradlew.bat`/`gradle-wrapper.jar` tidak lagi
      di-ignore (`android/.gitignore`) sehingga wrapper ikut ter-commit
      seperti template Flutter. Catatan: dua file wrapper belum ada di
      lingkungan ini (tanpa Flutter SDK) — akan muncul dan ter-commit pada
      `flutter build`/`flutter pub get` pertama di mesin developer.
- [x] **P3 — selesai di Batch 5 (2026-12-21):** D1 trade-off logging dicatat
      di README (tanpa crash reporting, sadar & terdokumentasi); D2 halaman
      Pengaturan punya `_isBusy` (tap ganda ekspor/backup diabaikan, snackbar
      proses tidak lagi 2 detik); D3 nama file backup kini sampai detik; D4
      folder backup sementara dipangkas ke 5 file terbaru; D5 hutang pin
      `flutter_native_splash` vs `excel` dicatat di README; D6 kursor
      `ThousandsSeparatorFormatter` dipertahankan. Test: 5 formatter +
      1 pruning backup + 1 tap ganda pengaturan.
- [x] **P2 — selesai di Batch 6 (2026-12-21):** orientasi diselaraskan —
      iOS portrait-only (termasuk iPad + `UIRequiresFullScreen`), Android
      `android:screenOrientation="portrait"`, dan
      `ITSAppUsesNonExemptEncryption=false` ditambahkan. Semua dijaga
      `test/platform_config_test.dart` (manifest, `file_paths.xml`, plist).

Catatan: `.github/workflows/diag.yml` bisa dipakai untuk membaca hasil
`flutter analyze`/`flutter test` sebagai komentar commit — buat commit dengan
`[diag]` di pesannya.

## Audit mendalam putaran kedua (2026-12-22) — dikerjakan

Rincian: **[`docs/AUDIT-2026-12-22.md`](AUDIT-2026-12-22.md)** (19 temuan:
1 P0, 2 P1, 7 P2, 9 P3; plus 6 klaim yang diperiksa dan **tidak** terbukti).

- [x] **E1 (P0) — batas akhir anggaran 00:00 hari terakhir.**
      `ManageBudget.normalizeRange` menormalkan `startDate` ke awal hari dan
      `endDate` ke `23:59:59.999` untuk semua jalur tulis; migrasi **v5**
      memperbaiki baris lama sekaligus mengembalikan anggaran yang terlanjur
      terarsip di hari terakhirnya. Dampak: anggaran tidak hilang di hari
      terakhir, transaksi hari itu ikut `spentAmount`, notifikasi tetap jalan.
      — 2026-12-22
- [x] **E2 (P1) — mode jurnal & sidecar restore.** `PRAGMA journal_mode =
      DELETE` dipaku di `AppDatabase.onConfigure` dan diuji; `wal_checkpoint`
      (no-op) beserta parameter `checkpointDatabase` dihapus; `_deleteSidecars`
      kini menghapus `-journal` juga. WAL sengaja tidak dipakai: validator
      restore membuka file backup read-only, dan WAL read-only baru ada sejak
      Android 11. — 2026-12-22
- [x] **E3 (P1) — izin notifikasi iOS.** `requestPermission` memakai
      `requestPermissions(alert/badge/sound)` di iOS/macOS, dan flag
      `notif_permission_asked` hanya diset bila dialog benar-benar tampil.
      — 2026-12-22
- [x] **E4 (P2) — tap notifikasi membuka halaman Anggaran.**
      `NotificationService.payloads` + `TabNavigationController` di DI;
      `HomePage` mendengarkan controller (dan menulis balik saat user mengetuk
      bottom navigation). — 2026-12-22
- [x] **E5 (P2) — receiver notifikasi terjadwal** dihapus dari manifest
      (sisa fitur pengingat yang sudah dilepas), dijaga `platform_config_test`.
      — 2026-12-22
- [x] **E6 (P2) — `insertBatch`** memakai `ConflictAlgorithm.ignore` (bukan
      `null` yang berarti ABORT). — 2026-12-22
- [x] **E7 (P2) — tiebreaker paginasi** `id DESC` supaya baris tidak dobel/
      hilang saat `created_at` sama. — 2026-12-22
- [x] **E11, E12, E14 (P3)** — `daysRemaining` per tanggal & inklusif,
      `getExpiredBudgets` berurut, `DateFormatter` memakai `static final`.
      — 2026-12-22
- [x] **E18 (P3) — checklist perangkat** bagian 3 ditulis ulang untuk rollback
      journal (bukan WAL), plus langkah menguji pembersihan `-journal` palsu.
      — 2026-12-22
- [x] **E15 (P3) — migrasi tidak membuang data.** `_moveAside` mengembalikan
      nama tabel cadangan; kalau `budgets_migrasi_gagal` sudah terpakai, tabel
      lama dipindah ke `budgets_migrasi_gagal_<epoch>`, dan `DROP` hanya dipakai
      sebagai jalan terakhir (dicatat di log). — 2026-12-22
- [x] **E19 (P3) — seed kategori tidak menahan splash.** Dipindah ke
      `seedDefaultCategories()` setelah `runApp`; `CategoryCubit` menyegarkan
      diri lewat `DataChangeNotifier`. — 2026-12-22
- [x] **E16 (P3) — satu query total.** `TransactionRepository.getTotals`
      menghitung pemasukan+pengeluaran sekaligus untuk daftar transaksi.
      — 2026-12-22
- [x] **E17 (P3) — ID notifikasi stabil.** Hash FNV-1a dari `categoryId`.
      — 2026-12-22
- [x] **E13 (P3) — API mati dibuang** (`cancel`/`cancelAll`, `formatMedium`,
      `DataChangeNotifier.dispose`, pembungkus `archiveBudget`).
      `DateRange.daily` ternyata masih dipakai → dipertahankan. — 2026-12-22
- [x] **E10 (P2) — nama kategori unik.** `ManageCategory.add/update` menolak
      duplikat (case-insensitive) dan cubit menampilkan pesan validasinya.
      — 2026-12-22
- [x] **E9 (P2) — sebagian:** periode ekspor dipilih user
      (`ExportPeriodDialog`) dan jumlah baris dibatasi 5.000. Pembuatan dokumen
      masih di main isolate (lihat audit). — 2026-12-22
- [ ] **E8 (P2)** — menunggu `fl_chart`/`flutter_slidable` mendukung
      `material_ui`; alasan lengkap di `docs/AUDIT-2026-12-22.md`.
