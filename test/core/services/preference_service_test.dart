import 'package:fintrack/core/services/preference_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late PreferenceService service;

  Future<void> createService([Map<String, Object> values = const {}]) async {
    SharedPreferences.setMockInitialValues(values);
    service = PreferenceService(await SharedPreferences.getInstance());
  }

  test('default mode tema adalah system (0)', () async {
    await createService();

    expect(service.getThemeMode(), 0);
  });

  test('menyimpan lalu membaca ulang index mode tema', () async {
    await createService();

    await service.saveThemeMode(2);

    expect(service.getThemeMode(), 2);
  });

  test('nilai tersimpan dibaca kembali oleh instance baru', () async {
    await createService({'theme_mode': 1});

    expect(service.getThemeMode(), 1);
  });
}
