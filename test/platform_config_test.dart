import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Buang komentar XML supaya penjaga konfigurasi tidak "tertipu" oleh teks
/// penjelasan (mis. komentar yang menyebut atribut yang justru dilarang).
String _withoutComments(String xml) {
  return xml.replaceAll(RegExp(r'<!--.*?-->', dotAll: true), '');
}

/// Penjaga konfigurasi platform yang tidak terlihat dari test widget.
///
/// Nilai-nilai ini pernah salah dan berdampak nyata (data ikut backup
/// otomatis, FileProvider mengekspos seluruh penyimpanan, orientasi iOS
/// berbeda dari Android). Test ini murah dan berjalan di CI tanpa device.
void main() {
  group('AndroidManifest', () {
    final manifest = _withoutComments(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
    );

    test('backup otomatis Android dimatikan', () {
      expect(manifest, contains('android:allowBackup="false"'));
      expect(manifest, contains('android:dataExtractionRules='));
      expect(manifest, contains('android:fullBackupContent="false"'));
    });

    test('receiver notifikasi terjadwal tidak didaftarkan', () {
      // Fitur pengingat sudah dilepas; tanpa izin RECEIVE_BOOT_COMPLETED
      // receiver ini hanya konfigurasi mati.
      expect(manifest, isNot(contains('ScheduledNotificationReceiver')));
      expect(manifest, isNot(contains('ScheduledNotificationBootReceiver')));
      expect(manifest, isNot(contains('android.intent.action.BOOT_COMPLETED')));
    });

    test('izin boot tidak diminta', () {
      // Tidak ada notifikasi terjadwal, jadi reschedule setelah reboot
      // tidak dibutuhkan.
      expect(
        manifest,
        isNot(contains('android.permission.RECEIVE_BOOT_COMPLETED')),
      );
    });

    test('orientasi portrait dipaku', () {
      expect(manifest, contains('android:screenOrientation="portrait"'));
    });
  });

  group('FileProvider', () {
    test('hanya mengekspos folder cache', () {
      const path = 'android/app/src/main/res/xml/file_paths.xml';
      final filePaths = _withoutComments(File(path).readAsStringSync());

      expect(filePaths, contains('<cache-path'));
      expect(
        filePaths,
        isNot(contains('<external-path')),
        reason: 'external-path terbuka ke seluruh penyimpanan eksternal',
      );
    });
  });

  group('Info.plist', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();

    test('orientasi hanya portrait', () {
      expect(plist, contains('UISupportedInterfaceOrientations'));
      expect(plist, isNot(contains('UIInterfaceOrientationLandscapeLeft')));
      expect(plist, contains('UIRequiresFullScreen'));
    });

    test('status enkripsi diisi untuk App Store Connect', () {
      expect(plist, contains('ITSAppUsesNonExemptEncryption'));
    });
  });
}
