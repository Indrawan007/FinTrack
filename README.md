# FinTrack — Pencatatan Keuangan Pribadi (Offline)

Aplikasi Flutter untuk mencatat pemasukan/pengeluaran, memantau anggaran per
kategori, dan melihat analitik keuangan. **100% offline** — semua data disimpan
di SQLite lokal, tanpa server dan tanpa akun.

## Fitur

| Fitur | Keterangan |
| --- | --- |
| Catat transaksi | Pemasukan/pengeluaran, kategori, catatan, tanggal |
| Edit transaksi | Ketuk kartu di Beranda/Riwayat untuk mengubah transaksi |
| Riwayat | Daftar per tanggal, dimuat bertahap 20 baris (infinite scroll) |
| Ringkasan | Total pemasukan, pengeluaran, saldo, per kategori |
| Analitik | Tren, perbandingan periode, distribusi pengeluaran (grafik) |
| Anggaran | Limit per kategori dengan rentang tanggal, status & peringatan |
| Notifikasi lokal | Peringatan saat anggaran mendekati/melewati limit; mengetuk notifikasi membuka tab Anggaran |
| Ekspor | PDF dan Excel, lalu dibagikan lewat share sheet |
| Backup / Restore | File `.db` yang divalidasi (integritas + skema) sebelum dipulihkan |
| Tema | Light / dark / ikuti sistem |

Nominal uang disimpan sebagai **integer rupiah utuh** (bukan float) di SQLite,
jadi penjumlahan berkali-kali tidak pernah memunculkan sisa pembulatan.
Backup dari versi lama (skema < 4) tetap bisa dipulihkan: saat dibuka, migrasi
v4 membulatkan nominal lama ke rupiah terdekat.

## Menjalankan

Prasyarat: Flutter 3.50+ (Dart 3.14+) — kode memakai
`package:material_ui/material_ui.dart` (Material sejak 3.50 berada di paket
terpisah, `package:flutter/material.dart` sudah deprecated) dan
`Color.withValues()`. Untuk build Android: **JDK 21** (Gradle 9.5 tidak jalan
di Java 25, yang kini jadi default runner CI).
Target resmi hanya **Android dan iOS**;
folder `linux/`, `macos/`, `web/`, `windows/` sudah dihapus karena `sqflite`,
notifikasi lokal, dan share sheet bergantung pada plugin mobile.

```bash
flutter pub get
flutter run
```

> Catatan: `pubspec.lock` pada repo ini dibuat sebelum `go_router` dan
> `permission_handler` dihapus, jadi jalankan `flutter pub get` sekali untuk
> menyegarkan lock file.

## Test

```bash
flutter test
```

Struktur test mengikuti struktur `lib/`:

```
test/
├── core/utils/            # formatter, validator, extensions
├── data/database/         # schema v4 + migrasi v3 -> v4 (sqflite_common_ffi)
├── data/daos/             # CategoryDao, TransactionDao, BudgetDao
├── domain/                # entity & usecase
├── presentation/cubits/   # SummaryCubit, TransactionCubit, BudgetCubit
└── presentation/pages/    # widget test Beranda, form transaksi, sheet anggaran
```

Test DAO memakai SQLite in-memory lewat `sqflite_common_ffi`, jadi tidak butuh
device/emulator:

```dart
setUpAll(() {
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;
});
```

## Arsitektur

Clean Architecture sederhana dengan BLoC/Cubit dan GetIt:

```
lib/
├── core/            # konstanta, tema, service, utils, DI
├── data/            # model, DAO (sqflite), implementasi repository
├── domain/          # entity, kontrak repository, usecase
└── presentation/    # cubit, halaman, widget
```

### Alur data

```
UI (Page) → Cubit → Usecase → Repository → DAO → SQLite
```

Lapisan database dipisah per tanggung jawab: `data/database/schema.dart` memuat
seluruh DDL tabel + index (`DatabaseSchema.createAll` untuk instalasi baru),
`data/database/migrations/` menyimpan satu file per lompatan versi
(`BudgetsV3Migration`, `MoneyIntegerMigration`), dan `app_database.dart` hanya
mengurus koneksi, urutan migrasi, serta utility (`close`, `deleteDatabase`).

### Sinkronisasi antar halaman

Setiap cubit data didaftarkan sebagai **factory** di DI (`lib/core/di/injection.dart`),
jadi satu halaman memegang satu instance dan menutupnya di `dispose()`.

Perubahan data di-broadcast lewat `DataChangeNotifier`
(`lib/core/services/data_change_notifier.dart`). Cubit yang masih hidup
mendengarkan stream tersebut lalu memuat ulang datanya sendiri, sehingga
Beranda/Riwayat/Ringkasan/Anggaran tetap sinkron tanpa berbagi instance.

### Halaman Pengaturan

`settings_page.dart` mengurus aksi (ekspor PDF, backup, restore) dan
snackbar-nya. Widget tampilannya ada di
`lib/presentation/pages/settings/widgets/`:

| File | Isi |
| --- | --- |
| `settings_section_header.dart` | judul kecil pemisah kelompok pengaturan |
| `setting_card.dart` | baris pengaturan: ikon, judul, subjudul, panah |
| `theme_toggle_card.dart` | pilihan tema (sistem / terang / gelap) |

Database memakai **rollback journal** (`PRAGMA journal_mode = DELETE`, dipaku di
`AppDatabase.onConfigure` dan diuji `app_database_test`), bukan WAL. Alasannya:
backup menyalin satu file `.db` (pada mode ini semua transaksi yang sudah commit
berada di file utama), dan validator restore membuka file backup dengan
`readOnly: true` — WAL baru bisa dibaca read-only sejak SQLite 3.22
(Android 11), sedangkan `minSdk` aplikasi ini 24. Restore menutup koneksi aktif
lebih dulu, lalu menghapus `fintrack.db-journal`/`-wal`/`-shm` milik database
lama sebelum dan sesudah file backup ditimpa — sisa jurnal lama kalau dibiarkan
bisa diputar balik SQLite ke database baru dan membuat datanya campur.

### Beranda

`home_page.dart` (143 baris) hanya mengurus bottom navigation, pemilihan
`TransactionCubit`, dan tab lazy (`IndexedStack` baru membangun tab saat
pertama dibuka). Isi Beranda ada di `lib/presentation/pages/home/widgets/`:

| File | Isi |
| --- | --- |
| `home_content.dart` | `RefreshIndicator` + urutan header/ringkasan/daftar |
| `home_header.dart` | nama app, bulan berjalan, tombol Pengaturan |
| `home_summary_card.dart` | kartu saldo (0 saat data belum termuat) |
| `home_section_header.dart` | judul "Transaksi Terakhir" + tombol Lihat Semua |
| `home_transaction_list.dart` | daftar 5 transaksi terbaru, aksi hapus, buka editor |
| `see_all_transactions_card.dart` | ajakan membuka halaman Riwayat |
| `empty_transaction_placeholder.dart` | state kosong |
| `error_placeholder.dart` | state gagal + tombol coba lagi |

### Halaman Anggaran

`budget_page.dart` hanya berisi halaman dan orkestrasi. Widget-nya dipecah ke
`lib/presentation/pages/budget/widgets/`:

| File | Isi |
| --- | --- |
| `budget_list_view.dart` | daftar anggaran + banner peringatan + empty state |
| `budget_card.dart` | kartu anggaran: kategori, nominal, sisa waktu, progress |
| `card_action_menu.dart` | menu titik-tiga (Edit / Hapus) + `CardAction` |
| `budget_status_badge.dart` | badge "Mendekati/Melewati batas" |
| `budget_alert.dart` | banner peringatan di atas daftar |
| `add_budget_sheet.dart` | bottom sheet tambah/edit anggaran (state form + simpan) |
| `budget_sheet_chrome.dart` | handle bar, header, dan tombol aksi bawah sheet |
| `budget_form_fields.dart` | barrel/re-export widget form anggaran (API lama tetap) |
| `section_label.dart` | label bagian form |
| `category_selector.dart` | grid kategori, tile, kartu info kategori |
| `amount_input.dart` | input nominal + pemisah ribuan |
| `date_range_picker.dart` | pemilih rentang tanggal + kartu tanggal |
| `quick_range_presets.dart` | chip preset rentang cepat |
| `quick_amount_buttons.dart` | chip nominal cepat |
| `budget_preview.dart` | estimasi pengeluaran per hari/minggu |

Pembuatan `BudgetEntity` (termasuk ID `uuid`) ada di `ManageBudget.createBudget`
/ `updateBudget`, bukan di widget.

### Analytics

`analytics_page.dart` hanya berisi halaman + `TabController` + penyedia cubit.
Tab dan widget pendukungnya ada di
`lib/presentation/pages/analytics/widgets/`:

| File | Isi |
| --- | --- |
| `date_range_filter.dart` | chip Weekly / Monthly / Yearly |
| `trend_tab.dart` | tab 1 — line chart trend + kartu ringkasan |
| `comparison_tab.dart` | tab 2 — bar chart + tabel per periode |
| `distribution_tab.dart` | tab 3 — pie chart + detail kategori |
| `chart_legend.dart` | legend income/expense |
| `trend_summary_cards.dart` | kartu total masuk, keluar, selisih |
| `period_summary_table.dart` | tabel ringkasan per periode |
| `category_detail_list.dart` | daftar detail kategori + progress bar |

Widget chart-nya ada di `lib/presentation/widgets/charts/`:

| File | Isi |
| --- | --- |
| `trend_line_chart.dart` | `LineChartData` + interaksi sentuh |
| `trend_line_series.dart` | titik data, styling garis, isi tooltip |
| `trend_axis_titles.dart` | label sumbu bawah (Sen/M1/Jan) & kiri (nominal) |
| `balance_bar_chart.dart` | `BarChartData` + interaksi sentuh |
| `balance_bar_series.dart` | group bar, rod, dan isi tooltip |
| `balance_axis_titles.dart` | label sumbu + deteksi rentang mingguan/bulanan/tahunan |

### Form Transaksi

`add_transaction_page.dart` mengurus state editor (tipe, kategori, nominal,
tanggal, simpan). Bagian form-nya widget terpisah di
`lib/presentation/pages/home/add_transaction/widgets/`:

| File | Isi |
| --- | --- |
| `transaction_type_toggle.dart` | toggle Pemasukan / Pengeluaran |
| `transaction_amount_field.dart` | input nominal + pemisah ribuan |
| `transaction_category_selector.dart` | grid kategori (BlocBuilder) + state kosong/error |
| `transaction_date_picker.dart` | field tanggal read-only + `showDatePicker` |
| `category_chip.dart` | chip kategori yang bisa dipilih |

### Ekspor

`export_service.dart` hanya mengurus file sementara + share sheet. Tata letak
tiap format punya file sendiri:

| File | Isi |
| --- | --- |
| `lib/core/services/export/pdf_report_builder.dart` | `build()` — menyusun halaman & font PDF |
| `lib/core/services/export/pdf/pdf_header_section.dart` | header: nama app, periode, waktu cetak |
| `lib/core/services/export/pdf/pdf_summary_section.dart` | tiga kartu ringkasan |
| `lib/core/services/export/pdf/pdf_transaction_table.dart` | tabel transaksi + warnanya |
| `lib/core/services/export/pdf/pdf_footer_section.dart` | footer + nomor halaman |
| `lib/core/services/export/pdf/pdf_report_style.dart` | palet warna, formatter, helper cell |
| `lib/core/services/export/excel_report_builder.dart` | `build()` — merakit workbook `.xlsx` |
| `lib/core/services/export/excel/excel_transaction_sheet.dart` | sheet "Transaksi" + baris total |
| `lib/core/services/export/excel/excel_summary_sheet.dart` | sheet "Ringkasan" + pengeluaran per kategori |
| `lib/core/services/export/excel/excel_sheet_style.dart` | palet warna & helper isi cell untuk kedua sheet |

Teks yang tercetak di dokumen (judul, nama kolom, footer, kalimat "Dicetak: …")
ada di `lib/core/constants/export_strings.dart`, dipakai bersama kedua builder
supaya judul kolom tidak berbeda antar format.

### Navigasi

Navigasi memakai `Navigator` bawaan Flutter dengan `IndexedStack` untuk 5 tab
utama. Dependency `go_router` sudah dihapus karena route-nya tidak pernah
dipakai (dead code).

## Izin platform (Android)

`android/app/src/main/AndroidManifest.xml` sengaja hanya mendeklarasikan:

- `POST_NOTIFICATIONS` — wajib Android 13+; tanpa ini dialog izin tidak
  muncul dan notifikasi anggaran tidak pernah tampil.

Izin penyimpanan **tidak** dideklarasikan: backup/restore memakai Storage
Access Framework (`file_picker`) dan share memakai `FileProvider` (dibatasi
ke folder cache).

`RECEIVE_BOOT_COMPLETED` sudah dilepas: tidak ada notifikasi terjadwal
(pengingat harian dulu disiapkan setengah jalan lalu dilepas), jadi reschedule
setelah reboot tidak dibutuhkan.

**Backup otomatis Android dimatikan.** Database keuangan tidak boleh ikut
cloud backup atau device-to-device transfer tanpa sepengetahuan user, jadi
`android:allowBackup="false"` + `android:fullBackupContent="false"` dan
`res/xml/data_extraction_rules.xml` (API 31+) mengecualikan semua domain.
Backup dilakukan lewat menu Pengaturan: file `.db` yang divalidasi, disimpan
di tempat yang user pilih.

**Orientasi portrait** dipaku konsisten di tiga tempat: `main.dart`
(`setPreferredOrientations`), `android:screenOrientation="portrait"`, dan
`UISupportedInterfaceOrientations` di `ios/Runner/Info.plist` (plus
`UIRequiresFullScreen` agar pembatasan di iPad sah). `ITSAppUsesNonExemptEncryption`
diisi `false` supaya App Store Connect tidak menanyakan hal yang sama tiap
rilis. Semuanya dijaga test `test/platform_config_test.dart` (berjalan di CI
tanpa device).

## Build rilis (Android)

`applicationId`/`namespace` Android dan bundle ID iOS keduanya **`app.fintrack`**.

Toolchain Android mengikuti template `flutter create` di SDK stable saat ini:
Gradle **9.5.0**, AGP **9.3.1**, Kotlin **2.4.20**, compileSdk/targetSdk 36.
Gradle 8.10.2 yang lama ditolak Flutter 3.50 (minimum 9.3.1), dan AGP 9
menolak modul plugin yang `compileSdk`-nya lebih rendah dari dependency-nya —
karena itu `android/build.gradle.kts` menaikkan `compileSdk` semua modul
Android ke 36 (lihat komentar `forceCompileSdk`).

```bash
# 1. Buat keystore sekali saja (simpan di luar repo!)
keytool -genkey -v -keystore ~/fintrack-upload.jks \
  -keyalg RSA -keysize 2048 -validity 10000 -alias fintrack

# 2. Siapkan konfigurasi signing
cp android/key.properties.example android/key.properties
#    lalu isi storePassword / keyPassword / keyAlias / storeFile

# 3. Build
flutter build appbundle --release   # untuk Play Store
flutter build apk --release         # untuk uji langsung
```

`android/key.properties` dan file `*.jks` sudah masuk `.gitignore`. Bila file
itu tidak ada, build rilis otomatis memakai signing **debug** agar tetap bisa
dijalankan — tanda tangan seperti itu ditolak Play Store, jadi hanya untuk uji
lokal. `isMinifyEnabled`/`isShrinkResources` sengaja masih `false` sampai
release build diuji di device.

Catatan: mengganti `applicationId` membuat aplikasi dianggap paket baru oleh
Android, jadi data lokal (DB) pada instalasi lama tidak ikut terbawa.

## Logging

Gunakan `AppLogger` (`lib/core/utils/app_logger.dart`), bukan `print`:

```dart
AppLogger.debug('memuat transaksi');            // hanya di debug mode
AppLogger.error('gagal simpan', error: e);      // tetap tercatat di release
```

**Trade-off yang disadari:** log hanya masuk ke `developer.log` (logcat) —
tidak ada crash reporting atau penyimpanan log ke file. Untuk aplikasi
keuangan offline ini, data tidak boleh keluar perangkat tanpa izin user, jadi
tidak ada SDK analitik/crash yang dikirim ke jaringan. Konsekuensinya, error
yang terjadi di HP user hanya bisa ditelusuri bila user mengambil logcat
sendiri; bila suatu saat butuh diagnosa lapangan, tambahkan penulisan log ke
`getApplicationSupportDirectory()` (tetap lokal, tanpa jaringan).

## CI

`.github/workflows/ci.yml` punya dua job pada setiap push/PR:

1. **Analyze & Test** — `flutter pub get`, `flutter analyze` (tanpa
   `--no-fatal-infos`/`--no-fatal-warnings`), `dart format
   --set-exit-if-changed .`, lalu `flutter test --coverage`. Setelah itu
   langkah **Gate coverage** menulis angka line coverage ke halaman job dan
   **menggagalkan build** bila turun di bawah `MIN_COVERAGE` (sekarang **95%**;
   angka aktual **95,3%** — 3758/3942 baris). `coverage/lcov.info` diunggah
   sebagai artifact (disimpan 7 hari). Naikkan ambang bertahap mengikuti
   bertambahnya test, jangan diturunkan tanpa alasan di PR.
2. **Build APK (release)** — hanya jalan bila job pertama hijau. Memakai JDK 21
   (Gradle 9.5 belum mendukung Java 25), dan menghasilkan artifact
   `fintrack-release-apk` yang bisa langsung dipasang di device. APK itu
   bertanda tangan **debug** (CI tidak punya keystore), jadi bukan untuk Play
   Store. Status saat
ini: **0 error, 0 warning, 0 info**, seluruh file sudah `dart format`-clean,
400 test hijau.

Tipografi memakai **Inter yang dibundel** di `assets/fonts/` (400/500/600/700
+ italic, lisensi SIL OFL) — `google_fonts` sudah dilepas, jadi tidak ada
pengambilan font dari jaringan, termasuk untuk ekspor PDF.

Catatan migrasi Material: seluruh widget memakai `package:material_ui`
(`pubspec.yaml`: `material_ui: ^1.14.0`). Tiga penyesuaian yang perlu diketahui
saat menambah kode baru:

1. **Import**: pakai `package:material_ui/material_ui.dart`, bukan
   `package:flutter/material.dart`. Jangan impor keduanya di satu file —
   kelasnya bernama sama tetapi bertipe berbeda (`ambiguous_import`).
2. **Lokalisasi**: `localizationsDelegates` memakai
   `GlobalMaterialLocalizations.delegates` dari `material_ui` (sudah mencakup
   delegate Cupertino dan Widgets). `package:flutter_localizations` tidak
   diimpor di `app.dart` karena masih mengekspor kelas dengan nama yang sama.
3. **Dependency yang belum migrasi** (`google_fonts`, `fl_chart`,
   `flutter_slidable`): `AppTheme` memetakan `TextTheme` lama ke `TextTheme`
   `material_ui` lewat `_remapTextTheme`, dan `MaterialApp.builder` membungkus
   aplikasi dengan `MaterialUiCompatibilityBridge`. Keduanya bisa dihapus
   setelah dependency tersebut pindah ke `material_ui`.

`.github/workflows/diag.yml` adalah workflow diagnostik opsional: buat commit
yang pesannya mengandung `[diag]`, lalu hasil `flutter analyze` + `flutter test`
diposting sebagai komentar pada commit itu (dipakai saat log Actions tidak bisa
dibuka langsung).

Hal-hal yang **tidak bisa** dibuktikan CI (keystore rilis, notifikasi
Android 13+, backup→restore nyata termasuk WAL, ekspor PDF, ikon launcher,
layout tablet, TalkBack) ada di
**[`docs/DEVICE-TEST-CHECKLIST.md`](docs/DEVICE-TEST-CHECKLIST.md)**.

## Audit putaran kedua (2026-12-22) — belum dikerjakan

Audit mendalam kedua setelah semua Batch 1–11 selesai ada di
**[`docs/AUDIT-2026-12-22.md`](docs/AUDIT-2026-12-22.md)**: 19 temuan
(1 P0, 2 P1, 7 P2, 9 P3), enam kandidat yang **tidak terbukti** (index,
`toMap()`, `integrity_check`, zona waktu, `OFFSET`, cast model), serta empat
celah test yang menjelaskan kenapa 400 test & 95,3% tetap meloloskan bug
tersebut.

Yang paling penting: **batas akhir anggaran tersimpan 00:00 hari terakhir**
(E1), sehingga anggaran buatan UI hilang + terarsip di hari terakhirnya dan
pengeluaran hari itu tidak masuk `spentAmount`; **restore tidak menghapus
`-journal`** sementara mode jurnal tidak pernah dipaku (E2); dan **izin
notifikasi iOS tidak pernah diminta** (E3).

Status tindak lanjutnya ada di bagian atas dokumen tersebut: E1–E7, E11, E12,
dan E14 sudah diperbaiki (dijaga test), sedangkan E8, E9, E10, E13, dan
E15–E19 sengaja ditunda beserta alasannya per temuan.

**Yang berubah dari rencana awal:** WAL **tidak** diaktifkan. Backup menyalin
satu file `.db` dan validator restore membukanya `readOnly: true`, sementara WAL
read-only baru bisa dibaca sejak Android 11 — `minSdk` di sini 24. Jadi mode
jurnal dipaku ke rollback journal (`PRAGMA journal_mode = DELETE`) dan
restore menghapus `-journal`/`-wal`/`-shm`.

## Batch perbaikan pasca-audit (2026-12-21)

Temuan audit yang paling berdampak sudah dikerjakan (rincian:
[`docs/AUDIT-2026-12-21.md`](docs/AUDIT-2026-12-21.md)).

**Tindak lanjut audit 2026-12-22 (E1–E7, E11, E12, E14):**

- [x] **E1 — batas akhir anggaran:** semua jalur tulis memakai
      `ManageBudget.normalizeRange` (awal hari → `23:59:59.999`), migrasi **v5**
      memperbaiki data lama, `daysRemaining` dihitung per tanggal & inklusif.
      — 2026-12-22
- [x] **E2 — mode jurnal & sidecar:** `PRAGMA journal_mode = DELETE` dipaku
      (diuji), checkpoint WAL no-op dihapus, `-journal` ikut dibersihkan saat
      restore. — 2026-12-22
- [x] **E3 — izin notifikasi iOS:** diminta lewat `requestPermissions`, flag
      "sudah ditanya" hanya diset bila dialog benar-benar tampil. — 2026-12-22
- [x] **E4 — tap notifikasi membuka tab Anggaran:** payload
      `navigate:budget` dialirkan `NotificationService.payloads` ke
      `TabNavigationController`; `HomePage` memindahkan tab tanpa kehilangan
      state tab lain. — 2026-12-22
- [x] **E5 — receiver notifikasi terjadwal** dihapus dari manifest dan dijaga
      test konfigurasi platform. — 2026-12-22
- [x] **E6 — `insertBatch`** memakai `ConflictAlgorithm.ignore`. — 2026-12-22
- [x] **E7 — paginasi** memakai tiebreaker `id DESC` agar tidak ada baris dobel
      atau hilang saat `created_at` sama. — 2026-12-22
- [x] **E14 — `DateFormatter`** menyimpan `DateFormat` per pola sebagai
      `static final`. — 2026-12-22
- [x] **E9 — ekspor:** periode dipilih user (24 bulan terakhir) dan jumlah
      baris dibatasi 5.000 dengan pesan jelas; pembuatan dokumen masih di main
      isolate (dicatat sebagai pekerjaan lanjutan). — 2026-12-22
- [x] **E10 — nama kategori unik:** `ManageCategory` menolak duplikat
      (tanpa peduli huruf besar/kecil) sehingga ringkasan per kategori tidak
      lagi menggabungkan dua kategori berbeda. — 2026-12-22
- [x] **E13 — API mati dibuang:** `cancel`/`cancelAll`, `formatMedium`,
      `DataChangeNotifier.dispose`, pembungkus `archiveBudget`.
      — 2026-12-22
- [x] **E15 — migrasi `budgets` tidak membuang data:** tabel lama selalu
      disingkirkan sebagai cadangan (nama bercap waktu bila perlu), `DROP`
      hanya jalan terakhir. — 2026-12-22
- [x] **E16 — satu query total** untuk daftar transaksi
      (`TransactionRepository.getTotals`). — 2026-12-22
- [x] **E17 — ID notifikasi anggaran** dari hash `categoryId` yang stabil, jadi
      dua kategori bernama sama tidak saling menimpa. — 2026-12-22
- [x] **E19 — seed kategori di belakang layar:** dijalankan setelah `runApp`,
      splash tidak lagi menunggu 13 insert di setiap cold start. — 2026-12-22

**Batch 6 — sisa P1 & C10:**

- [x] **B2 — backup otomatis Android dimatikan:**
      `android:allowBackup="false"`, `android:fullBackupContent="false"`, dan
      `res/xml/data_extraction_rules.xml` yang mengecualikan semua domain
      (cloud backup & device transfer). — 2026-12-21
- [x] **B7 — pengingat setengah jadi dilepas:** channel
      `fintrack_reminder`, `NotificationStrings.channelReminder*`, izin
      `RECEIVE_BOOT_COMPLETED`, dan `tz.initializeTimeZones()` dihapus.
      Notifikasi peringatan anggaran tetap ada (satu channel). Fitur
      pengingat harian secara sadar **tidak** dibuat — dicatat di
      `notification_service.dart` apa yang perlu ditambahkan bila nanti
      diinginkan. — 2026-12-21
- [x] **C10 — iOS & Android diselaraskan:** iOS portrait-only (termasuk iPad,
      dengan `UIRequiresFullScreen`), Android `screenOrientation="portrait"`,
      dan `ITSAppUsesNonExemptEncryption=false`. Dijaga test konfigurasi
      platform. — 2026-12-21

**Batch 5 — polish & hutang kecil:**

- [x] **Wrapper Gradle tidak lagi di-ignore (C11):** baris `gradlew`,
      `gradlew.bat`, dan `gradle-wrapper.jar` dihapus dari
      `android/.gitignore`, jadi file wrapper ikut ter-commit seperti template
      resmi Flutter. — 2026-12-21
- [x] **Dokumen usang dirapikan (C8):** angka test/coverage, status ikon
      adaptive (sudah di-generate), ukuran file besar, dan catatan historis
      ("112 info") diperjelas sebagai kondisi saat itu. — 2026-12-21
- [x] **Pengaturan punya status sibuk (D2):** `SettingsPage` kini
      *stateful* dengan `_isBusy`; tap ganda saat ekspor/backup/restore
      diabaikan, dan snackbar proses tidak lagi hilang sendiri setelah 2 detik
      (ditutup saat hasilnya tampil). — 2026-12-21
- [x] **Nama file backup unik sampai detik (D3):** `..._HHmmss.db`, jadi dua
      backup dalam satu menit tidak saling menimpa. — 2026-12-21
- [x] **Folder backup sementara dipangkas (D4):** maksimal 5 file terbaru
      disimpan, sisanya dihapus setelah share berhasil. — 2026-12-21
- [x] **Kursor formatter nominal (D6):** `ThousandsSeparatorFormatter`
      mempertahankan posisi kursor berdasarkan jumlah digit di kirinya, jadi
      menyunting di tengah angka tidak lagi melompat ke ujung. — 2026-12-21

**Batch 4 — konsistensi teks & batas input:**

- [x] **Teks UI masuk konstanta (C3):** label default `ConfirmDialog`
      (`AppStrings.delete`/`cancel`), `DateFormatter.formatRelative`
      (`AppStrings.today`/`yesterday`), fallback nama kategori notifikasi
      (`AppStrings.unknownCategory`), judul dialog file backup
      (`BackupStrings.pickDialogTitle`), `'Kategori'` di kartu transaksi, dan
      label hari/bulan chart yang tadinya disalin di dua file kini satu sumber:
      `core/constants/chart_labels.dart`. — 2026-12-21
- [x] **Komentar `✅` sisa dibersihkan (C7)** di 7 tempat (kata-kata di
      belakangnya dipertahankan, hanya penandanya yang dibuang). — 2026-12-21
- [x] **Batas input nominal (C9):** `AppLimits.maxAmount` (Rp 999.999.999.999)
      + `LengthLimitingTextInputFormatter(12 digit)` di field nominal transaksi
      dan anggaran; validator menolak nilai di atas batas dengan
      `AppStrings.amountTooLarge` (menangkap data lama yang lebih besar).
      — 2026-12-21

**Batch 3 — kualitas & ketahanan:**

- [x] **Dead code dibuang:** `presentation/widgets/loading_overlay.dart`,
      `core/utils/validator.dart` (+ test-nya, karena hanya menguji kode mati),
      `BudgetEntity.timeProgress`, dan `BackupService.getLastBackupInfo`
      (memakai `listSync`/`statSync` yang memblokir UI). — 2026-12-21
- [x] **Dependency tak terpakai dilepas:** `printing` (tidak diimpor di mana
      pun), `cupertino_icons`, dan `integration_test` di `dev_dependencies`
      (folder `integration_test/` tidak ada). — 2026-12-21
- [x] **Pembukaan database di-memoize + downgrade ditolak.** `AppDatabase`
      menyimpan `Future` proses buka (`_opening`), jadi dua pemanggil
      bersamaan berbagi satu handle; `onDowngrade` melempar `StateError`
      eksplisit dan **tidak** membuat ulang database, supaya data tidak
      hilang saat user salah memasang APK versi lama. Dua test baru.
      — 2026-12-21

**Batch 2 — bug yang terlihat user:**

- [x] **Reload tidak lagi mengedipkan spinner penuh.** `TransactionCubit`
      menerima `keepCurrentData`; `reload()` (dipicu
      `DataChangeNotifier` setelah tambah/ubah/hapus) membiarkan daftar lama
      di layar, jadi Riwayat/Beranda tidak kosong sesaat. — 2026-12-21
- [x] **Pagination anti-basi.** `loadMore()` memakai nomor generasi: hasil
      halaman berikutnya yang selesai **setelah** reload dibuang, sehingga
      daftar tidak tercampur dan `_offset` tidak dobel. — 2026-12-21
- [x] **Pemakaian anggaran dicocokkan lewat `categoryId`**, bukan nama
      kategori (`CategoryDailyExpense.categoryId` + query `GROUP BY
      t.category_id`). Dua kategori bernama sama tidak lagi saling
      meminjam pengeluaran. — 2026-12-21
- [x] **Flag anti-spam notifikasi dipangkas.** `_markNotified` membuang key
      bertanggal selain hari ini, jadi preferensi tidak tumbuh satu entri
      per kategori per ambang per hari. — 2026-12-21
- [x] **Preset rentang tanggal tidak meleset.** Helper baru
      `DateTimeExtension.addMonthsClamped` dipakai chip "3 Bulan"/"1 Tahun":
      31 Jan + 3 bulan = 30 April (bukan 3 Mei). — 2026-12-21

**Batch 1 — data & rilis:**

- [x] **Backup konsisten** — database dipaku ke rollback journal
      (`PRAGMA journal_mode = DELETE`), jadi file `.db` yang disalin sudah
      memuat semua transaksi commit; hasil salinan tetap divalidasi
      `PRAGMA integrity_check`. — 2026-12-22 (sebelumnya memakai
      `wal_checkpoint`, yang ternyata no-op karena WAL tidak pernah aktif)
- [x] **Restore membersihkan sidecar** `-journal`/`-wal`/`-shm` milik database
      lama sebelum dan sesudah menimpa, supaya SQLite tidak memutar balik
      jurnal lama ke database baru. — 2026-12-22
- [x] **Double-tap simpan** tidak lagi membuat data ganda: halaman Tambah
      Transaksi dan sheet Anggaran punya penjaga `_isSaving`. — 2026-12-21
- [x] **`versionCode`/`versionName`** dibaca dari Flutter Gradle plugin
      (`pubspec.yaml`, bisa ditimpa `--build-number`), bukan dari
      `local.properties` yang tidak di-commit. — 2026-12-21
- [x] **`FileProvider` dibatasi** ke folder cache saja —
      `<external-path path="."/>` dihapus. — 2026-12-21
- [x] **Pesan error ramah di UI**: detail exception hanya masuk `AppLogger`,
      layar menampilkan `ErrorStrings`/`BackupStrings`/`AppStrings.exportFailed`.
      — 2026-12-21

## Diketahui / TODO

Daftar lengkap (dengan prioritas dan lokasi file) ada di
**[`docs/TODO.md`](docs/TODO.md)**.

- **Ikon adaptive.** `assets/icon/app_icon_foreground.png` memakai safe zone
  (artwork 62% kanvas) dan ikon launcher sudah di-generate
  (`mipmap-anydpi-v26/ic_launcher.xml` + `mipmap-*/ic_launcher.png`).
  Jalankan `dart run flutter_launcher_icons` hanya bila artwork berubah.
- **File besar tersisa:** `summary_page.dart` (266 baris) dan
  `add_transaction_page.dart` (313 baris) — keduanya di bawah 320 baris.
  (`export_service.dart`, `excel_report_builder.dart`, `backup_service.dart`,
  dan `app_database.dart` sudah dipecah.)
- **Test** sudah menyentuh util, entity, usecase, DAO/SQLite (lewat
  `sqflite_common_ffi`), kelima cubit, tujuh halaman (Beranda, Tambah, Ringkasan,
  Riwayat, Pengaturan, Analytics, Budget), `BackupValidator`,
  `PreferenceService`, `DataChangeNotifier`, `BudgetNotifierService`,
  `BackupService`, `ExportService` (PDF), `NotificationService`
  (lewat plugin Android palsu di `FlutterLocalNotificationsPlatform.instance`),
  dan chart `ExpensePieChart` (400 test, line coverage 95,3%). Tiap file test
  database memakai file SQLite sendiri (`AppDatabase.overrideDatabasePath`)
  karena test berjalan paralel. `BudgetNotifierService` diuji lewat fake
  `NotificationService`. Repository `TransactionRepositoryImpl` dan
  `CategoryRepositoryImpl` diuji lewat DAO + SQLite ffi sungguhan (bukan fake),
  dan widget `BudgetCard`/`BudgetListView`/`EmptyBudgetState` punya widget
  test sendiri. Migrasi `budgets` v2→v3, `SeeAllTransactionsCard`, dan
  `BudgetSummaryDialog` juga sudah teruji — tidak ada lagi file dengan cakupan
  0%; yang terendah sekarang `injection.dart` (2,3%),
  `transaction_category_selector.dart` (59,6%), dan `expense_pie_chart.dart`
  (60,5%).
- **Hutang dependency:** `flutter_native_splash` dikunci di `2.4.4` karena
  versi >= 2.4.6 butuh `archive ^4.x`, sedangkan `excel` 4.0.x mengunci
  `archive ^3.x`. Tinjau saat `excel` naik versi (atau bila ekspor Excel
  dilepas dari UI).
- **Rollback migrasi DB**: bila migrasi v3 gagal, tabel lama di-rename ke
  `budgets_migrasi_gagal` (tidak langsung dihapus) dan tabel baru dibuat kosong.
  Data anggaran lama perlu diselamatkan manual. Migrasi v4 (uang → `INTEGER`)
  menyimpan tabel lama sebagai `transactions_v3`/`budgets_v3`.

## Konvensi

- Semua teks UI statis ditaruh di `lib/core/constants/app_strings.dart`.
- Cubit wajib ditutup di `dispose()` halaman pemiliknya.
- Query database selalu lewat repository/usecase, bukan langsung dari UI.
