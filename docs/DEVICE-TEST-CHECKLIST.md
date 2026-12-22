# Checklist Uji Device — FinTrack 1.0.0

Dokumen ini berisi hal-hal yang **tidak bisa** dibuktikan oleh CI (unit/widget
test di `flutter test` berjalan tanpa device, tanpa plugin asli, tanpa UI
sistem). Semuanya wajib dicoba manual minimal sekali sebelum rilis ke Play
Store, lalu diulang pada perubahan yang menyentuh area terkait.

Status CI saat dokumen ini ditulis: `flutter analyze` 0/0/0, `dart format`
bersih, **400 test**, line coverage **95,3% (3758/3942)**, gate `MIN_COVERAGE`
**95%**, APK rilis terbangun (69,5 MB, tanda tangan **debug** di CI).

## 0. Persiapan

```bash
# APK uji (tanda tangan debug, cukup untuk semua uji fungsional)
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk

# Log aplikasi (AppLogger memakai developer.log dengan nama FinTrack)
adb logcat -c && adb logcat | grep -iE "fintrack|flutter"
```

Catat di tabel bawah: **device**, **versi Android/iOS**, **tanggal**, dan
**hasil (✅/❌)**. Untuk setiap ❌, sertakan potongan logcat 20 baris terakhir.

| Device | OS | Tanggal | Penguji |
| --- | --- | --- | --- |
| | | | |

---

## 1. Build & signing (rilis)

| # | Langkah | Hasil yang diharapkan | Tanda gagal |
| --- | --- | --- | --- |
| 1.1 | Buat keystore rilis, isi `android/key.properties` dari `key.properties.example` (file ini **tidak** masuk repo) | Build memakai sertifikat rilis, bukan debug | `flutter build appbundle` gagal "keystore not found" |
| 1.2 | `flutter build appbundle --release` | `.aab` terbentuk, `versionCode` naik dari rilis sebelumnya | Play Console menolak: "version code sudah dipakai" |
| 1.3 | Cek sertifikat: `keytool -printcert -jarfile app-release.apk` | SHA-256 sama dengan keystore rilis | Masih `CN=Android Debug` |
| 1.4 | Pasang di device bersih, buka aplikasi | Tidak crash di frame pertama, splash lalu Beranda | Layar putih > 3 detik / crash `ClassNotFoundException` |

> CI hanya membuktikan APK **terbangun**. APK dari CI bertanda tangan debug dan
> tidak bisa dipakai untuk Play Store maupun update di atas pemasangan rilis.

## 2. Notifikasi (Android 13+ / iOS)

Channel yang dipakai sekarang **hanya satu**: `fintrack_budget` (nama dari
`NotificationStrings.channelBudget`). Pengingat harian memang tidak dibuat.

| # | Langkah | Hasil yang diharapkan | Tanda gagal |
| --- | --- | --- | --- |
| 2.1 | Instal baru, **jangan** buka anggaran; cek Settings > Apps > FinTrack > Notifications | Izin belum diminta (aplikasi tidak meminta izin di startup) | Dialog izin muncul saat aplikasi pertama dibuka |
| 2.2 | Buat anggaran pertama (Anggaran > +), isi nominal & kategori, simpan | Dialog izin notifikasi Android 13+ muncul **sekali**; setelah diizinkan, channel `fintrack_budget` terlihat di pengaturan sistem | Dialog muncul berulang tiap simpan, atau tidak muncul sama sekali |
| 2.3 | Tolak izin, lalu buat anggaran kedua | Tidak ada crash, aplikasi tetap menyimpan anggaran | Crash / `SecurityException` |
| 2.4 | Isi pengeluaran sampai melewati limit anggaran | Notifikasi peringatan tampil di shade, judul/isi Bahasa Indonesia, tap membuka aplikasi | Notifikasi tidak muncul / muncul berkali-kali untuk transaksi yang sama |
| 2.5 | Matikan device 2 menit lalu nyalakan | Tidak ada notifikasi "tertunda" bertumpuk saat boot (izin `RECEIVE_BOOT_COMPLETED` sengaja dilepas) | Notifikasi lama muncul menumpuk |
| 2.6 | **iOS**: instal baru, buat anggaran pertama, isi pengeluaran sampai 85% | Dialog izin notifikasi muncul dan, setelah diizinkan, peringatan anggaran terlihat | Tidak ada dialog izin sama sekali (bug lama: `requestPermission()` hanya menangani Android — sudah diperbaiki, audit E3) |
| 2.7 | Buka tab **Riwayat**, lalu keluar dari aplikasi; isi pengeluaran sampai melewati limit (atau tunggu notifikasi anggaran), lalu ketuk notifikasinya | Aplikasi terbuka langsung di tab **Anggaran**, bukan di tab yang terakhir dibuka; tab lain tidak kehilangan posisi scroll | Tetap di tab terakhir (payload `navigate:budget` tidak terbaca — bug lama audit E4) |
| 2.8 | Ulangi 2.7 saat aplikasi **sudah terbuka** di tab Ringkasan | Pindah ke tab Anggaran tanpa animasi penuh (tab lain tetap hidup, tidak memuat ulang data) | Tab tidak berpindah, atau seluruh halaman dibangun ulang dari awal |

## 3. Backup → restore (risiko kehilangan data, prioritas tertinggi)

Backup otomatis Android **dimatikan** (`allowBackup=false`,
`dataExtractionRules`), jadi satu-satunya jalur pemulihan adalah file backup
manual ini.

> **Diperbarui (2026-12-22, audit E2/E18).** Aplikasi **tidak** memakai WAL:
> `AppDatabase.onConfigure` memaku `PRAGMA journal_mode = DELETE` (diuji di
> `app_database_test`), karena backup menyalin satu file `.db` dan validator
> restore membukanya read-only (WAL read-only baru ada sejak Android 11,
> sementara `minSdk` 24). Jadi yang berlaku adalah `fintrack.db-journal`, dan
> langkah 3.1–3.3 menguji salinan file biasa — bukan sinkronisasi WAL.
> Pastikan saja tidak ada `fintrack.db-wal` di `databases/`:
> `adb shell run-as app.fintrack ls -l databases/`.
> `_deleteSidecars` sekarang menghapus `-journal` juga; untuk mengujinya, buat
> file `databases/fintrack.db-journal` palsu, restore, lalu pastikan file itu
> **hilang**. (Jurnal palsu tidak bisa memicu rollback karena header/checksum-nya
> tidak valid, jadi uji ini memeriksa kebersihan file, bukan reproduksi korupsi.)

| # | Langkah | Hasil yang diharapkan | Tanda gagal |
| --- | --- | --- | --- |
| 3.1 | Catat 3 transaksi, **langsung** (tanpa menutup aplikasi) lakukan Pengaturan > Backup | Snackbar sukses, nama file `FinTrack_Backup_YYYY-MM-DD_HHmmss.db` | Gagal "database tidak ditemukan" padahal ada data |
| 3.2 | Buka file backup itu di aplikasi SQLite viewer | Ketiga transaksi (termasuk yang terakhir) ada | Transaksi terakhir hilang → file `.db` disalin sebelum commit/tertutup |
| 3.3 | Hapus semua transaksi, lalu restore file tadi | Data kembali utuh; setelah restore, **tutup paksa** aplikasi lalu buka lagi | Data kembali tapi hilang lagi setelah restart (sidecar `-wal`/`-shm` tidak terhapus) |
| 3.4 | Restore file yang bukan database (mis. `foto.jpg` yang di-rename) | Ditolak dengan pesan jelas, data lama **tidak** berubah | Aplikasi crash atau database jadi kosong |
| 3.5 | Restore file database dari versi skema lebih baru (kalau ada) | Ditolak (validasi versi skema) | Diterima lalu crash saat query |
| 3.6 | Setelah backup berkali-kali, cek folder cache aplikasi (`adb shell run-as app.fintrack ls cache`) | Maksimal 5 file `FinTrack_Backup_*` tersisa | Menumpuk puluhan file |
| 3.7 | Uninstall lalu install ulang, tanpa restore | Data kosong (memang begitu: tidak ada backup otomatis sistem) | Muncul data lama dari "auto backup" (berarti `allowBackup` bocor) |

## 4. Ekspor PDF & Excel

Font Inter dibundel di `assets/fonts/`, jadi ekspor tidak boleh menyentuh
jaringan.

| # | Langkah | Hasil yang diharapkan | Tanda gagal |
| --- | --- | --- | --- |
| 4.1 | Mode pesawat ON, ekspor PDF dari halaman Riwayat/Ringkasan | File terbentuk, share sheet muncul, PDF terbuka dengan huruf Inter (bukan kotak-kotak) | Teks jadi `□□□` (font tidak ter-embed) atau proses menunggu jaringan |
| 4.2 | Ekspor dengan catatan berisi emoji & karakter `&<>"'` | Semua karakter tampil apa adanya | Karakter hilang / PDF rusak |
| 4.3 | Ekspor saat belum ada transaksi | Pesan jelas, bukan PDF kosong tanpa penjelasan | Crash |
| 4.4 | Ekspor Excel, buka di Google Sheets/Excel | Header kolom rapi, nominal berupa angka (bukan teks), total benar | Nominal jadi teks, atau kolom bergeser |

## 5. Ikon & tampilan sistem

| # | Langkah | Hasil yang diharapkan | Tanda gagal |
| --- | --- | --- | --- |
| 5.1 | Lihat ikon launcher (adaptive icon) di home screen, app drawer, dan recent apps | Lingkaran/rounded tidak memotong logo (safe zone 66%) | Logo terpotong di tepi |
| 5.2 | Ganti wallpaper terang/gelap, aktifkan dark mode | Ikon tetap terbaca; tema aplikasi ikut gelap dan kontras teks cukup | Teks abu di atas abu |
| 5.3 | Putar device ke landscape | Aplikasi **tetap portrait** (Android & iOS dikunci) | Layar ikut berputar dan layout rusak |
| 5.4 | Buka di tablet / layar lebar | Grid kategori 3–4 kolom, chart tidak meluber | Elemen terpotong / overflow (garis kuning-hitam) |

## 6. Alur inti (smoke test manual)

| # | Langkah | Hasil yang diharapkan |
| --- | --- | --- |
| 6.1 | Tambah transaksi pemasukan & pengeluaran; ketuk Simpan dua kali cepat | Hanya **satu** transaksi tersimpan, tidak ada snackbar dobel |
| 6.2 | Edit transaksi lama | Baris yang sama berubah (id tetap), tidak membuat transaksi baru |
| 6.3 | Hapus transaksi (geser kartu) | Konfirmasi muncul, setelah dihapus total di Beranda/Ringkasan ikut berubah |
| 6.4 | Tambah kategori, pakai di transaksi, lalu hapus kategori itu | Kategori terpakai tidak bisa dihapus / pesan jelas; transaksi lama tidak hilang |
| 6.5 | Buat anggaran 1–3 (bulan berjalan), lalu **ubah tanggal device ke hari terakhir periode** dan buka halaman Anggaran | Anggaran masih tampil aktif, sisa hari = 0/hari terakhir, pengeluaran hari itu masuk `spentAmount` | Anggaran hilang/terarsip + dialog "sudah berakhir" padahal hari itu masih dalam periode (audit E1) |
| 6.6 | Gulir Riwayat sampai bawah (paginasi) | Halaman berikutnya termuat otomatis, tidak ada duplikat, tidak "berhenti" |
| 6.7 | Isi anggaran, lihat progress bar dan badge hamper/melewati batas | Warna & badge sesuai pemakaian, sisa hari benar |
| 6.8 | Buka Analytics, sentuh titik grafik & batang | Tooltip muncul, legenda pie bisa di-highlight |
| 6.9 | Pilih tanggal di form anggaran (DatePicker) | Tanggal tampil format Indonesia, "Durasi: N hari" ikut berubah |
| 6.10 | Matikan aplikasi (force stop) lalu buka lagi | Semua data tetap ada |

## 7. Aksesibilitas & teks

| # | Langkah | Hasil yang diharapkan | Tanda gagal |
| --- | --- | --- | --- |
| 7.1 | Perbesar ukuran teks sistem ke 1.3× dan 2.0× | Tidak ada overflow merah/kuning; tombol masih bisa ditekan | `RenderFlex overflowed` |
| 7.2 | Aktifkan TalkBack, telusuri Beranda & grafik | Grafik punya label terbaca, tombol punya nama | Grafik dibacakan sebagai "gambar" tanpa arti |
| 7.3 | Aktifkan "Remove animations"/kurangi animasi | Aplikasi tetap responsif, tidak ada animasi macet | Crash / frame putih |
| 7.4 | Gandakan nominal besar (mis. Rp 999.999.999.999) | Tidak overflow, tidak jadi angka negatif/NaN | Teks terpotong / nilai meluap |

---

## Setelah uji

1. Simpan tabel hasil di atas beserta log untuk setiap kegagalan.
2. Bila semua ✅: perbarui bagian "Verifikasi menunggu device" di
   `docs/AUDIT-2026-12-21.md` dan `README.md` menjadi tanggal uji sebenarnya.
3. Bila ada ❌: buat issue terpisah per temuan (gejala, langkah reproduksi,
   versi device/OS, log), bukan menumpuk di satu PR.
