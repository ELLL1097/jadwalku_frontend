import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/pengaturan_notifikasi_sheet.dart';

class AppPreferences {
  static const String _darkModeKey = 'settings.darkMode';
  static final ValueNotifier<bool> darkMode = ValueNotifier(false);

  static String _profileKey(int userId, String field) =>
      'user.$userId.profile.$field';

  static String _notificationKey(int userId, String field) =>
      'user.$userId.notifications.$field';

  static Future<void> initialize() async {
    final preferences = await SharedPreferences.getInstance();
    darkMode.value = preferences.getBool(_darkModeKey) ?? false;
  }

  static Future<void> setDarkMode(bool enabled) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setBool(_darkModeKey, enabled);
    if (!saved) {
      throw StateError('Gagal menyimpan pengaturan tema.');
    }
    darkMode.value = enabled;
  }

  static Future<Map<String, dynamic>?> loadProfile(int userId) async {
    final preferences = await SharedPreferences.getInstance();
    final name = preferences.getString(_profileKey(userId, 'name'));
    final status = preferences.getString(_profileKey(userId, 'status'));
    final major = preferences.getString(_profileKey(userId, 'major'));
    final level = preferences.getString(_profileKey(userId, 'level'));

    if (name == null && status == null && major == null && level == null) {
      return null;
    }

    return {
      'name': name,
      'status': status,
      'major': major,
      'level': level,
    };
  }

  static Future<void> saveProfile({
    required int userId,
    required String name,
    required String status,
    required String? major,
    required String level,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    final nameSaved =
        await preferences.setString(_profileKey(userId, 'name'), name);
    final statusSaved =
        await preferences.setString(_profileKey(userId, 'status'), status);
    final levelSaved =
        await preferences.setString(_profileKey(userId, 'level'), level);
    final majorSaved = major == null
        ? await preferences.remove(_profileKey(userId, 'major'))
        : await preferences.setString(_profileKey(userId, 'major'), major);

    if (!nameSaved || !statusSaved || !levelSaved || !majorSaved) {
      throw StateError('Gagal menyimpan data profil.');
    }
  }

  static Future<NotifikasiSettings> loadNotifications(int userId) async {
    final preferences = await SharedPreferences.getInstance();
    return NotifikasiSettings(
      enabled:
          preferences.getBool(_notificationKey(userId, 'enabled')) ?? true,
      menitSebelum:
          preferences.getInt(_notificationKey(userId, 'minutesBefore')) ?? 15,
      ulangCount: preferences.getInt(_notificationKey(userId, 'repeatCount')) ??
          2,
      ringtone: preferences.getString(_notificationKey(userId, 'ringtone')) ??
          'Chime Soft',
    );
  }

  static Future<void> saveNotifications(
    int userId,
    NotifikasiSettings settings,
  ) async {
    final preferences = await SharedPreferences.getInstance();
    final enabledSaved = await preferences.setBool(
      _notificationKey(userId, 'enabled'),
      settings.enabled,
    );
    final minutesSaved = await preferences.setInt(
      _notificationKey(userId, 'minutesBefore'),
      settings.menitSebelum,
    );
    final repeatSaved = await preferences.setInt(
      _notificationKey(userId, 'repeatCount'),
      settings.ulangCount,
    );
    final ringtoneSaved = await preferences.setString(
      _notificationKey(userId, 'ringtone'),
      settings.ringtone,
    );

    if (!enabledSaved || !minutesSaved || !repeatSaved || !ringtoneSaved) {
      throw StateError('Gagal menyimpan pengaturan notifikasi.');
    }
  }
}
