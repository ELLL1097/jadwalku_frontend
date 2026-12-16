import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jadwal_ku/services/api_service.dart';
import 'package:jadwal_ku/services/app_preferences.dart';
import 'package:jadwal_ku/widgets/pengaturan_notifikasi_sheet.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ApiService.clearSessionCookie();
    AppPreferences.darkMode.value = false;
  });

  test('dark mode is restored from local preferences', () async {
    await AppPreferences.setDarkMode(true);
    AppPreferences.darkMode.value = false;

    await AppPreferences.initialize();

    expect(AppPreferences.darkMode.value, isTrue);
  });

  test('profile and notification settings are restored per user', () async {
    await AppPreferences.saveProfile(
      userId: 7,
      name: 'Elll',
      status: 'Mahasiswa',
      major: 'Informatika',
      level: 'Semester 3',
    );
    const settings = NotifikasiSettings(
      enabled: true,
      menitSebelum: 20,
      ulangCount: 2,
      ringtone: 'Bell Crisp',
    );
    await AppPreferences.saveNotifications(7, settings);

    expect(await AppPreferences.loadProfile(7), {
      'name': 'Elll',
      'status': 'Mahasiswa',
      'major': 'Informatika',
      'level': 'Semester 3',
    });
    final savedNotifications = await AppPreferences.loadNotifications(7);
    expect(savedNotifications.enabled, settings.enabled);
    expect(savedNotifications.menitSebelum, settings.menitSebelum);
    expect(savedNotifications.ulangCount, settings.ulangCount);
    expect(savedNotifications.ringtone, settings.ringtone);
    expect(await AppPreferences.loadProfile(8), isNull);
  });

  test('profile is read from the matching logged-in user session', () async {
    await ApiService.saveSessionCookie({
      'id': 7,
      'name': 'Elll',
      'status_pendidikan': 'Mahasiswa',
      'jurusan': 'Sistem Informasi',
      'tingkat': 'Semester 7',
    });

    expect(await ApiService.loadSessionProfile(7), {
      'name': 'Elll',
      'status': 'Mahasiswa',
      'major': 'Sistem Informasi',
      'level': 'Semester 7',
    });
    expect(await ApiService.loadSessionProfile(8), isNull);

    await ApiService.saveSessionCookie({
      'id': 7,
      'name': 'Elll',
      'status_pendidikan': 'Mahasiswa',
      'tingkat': 'Semester 7',
    });
    expect(
      (await ApiService.loadSessionProfile(7))!.containsKey('major'),
      isFalse,
    );
  });
}
