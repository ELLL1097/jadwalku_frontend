import 'package:flutter/services.dart';

class ReminderSoundPlatform {
  static void unlock() {}

  static void preview(String ringtone) {
    SystemSound.play(SystemSoundType.alert);
  }

  static void startAlarm(String ringtone) {
    SystemSound.play(SystemSoundType.alert);
  }

  static void stopAlarm() {}

  static void requestNotificationPermission() {}

  static void showBrowserNotification(String title, String body) {}
}
