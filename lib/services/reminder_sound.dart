import 'reminder_sound_stub.dart'
    if (dart.library.js_interop) 'reminder_sound_web.dart';

class ReminderSound {
  static void unlock() => ReminderSoundPlatform.unlock();
  static void preview(String ringtone) => ReminderSoundPlatform.preview(ringtone);
  static void startAlarm(String ringtone) =>
      ReminderSoundPlatform.startAlarm(ringtone);
  static void stopAlarm() => ReminderSoundPlatform.stopAlarm();
  static void requestNotificationPermission() =>
      ReminderSoundPlatform.requestNotificationPermission();
  static void showBrowserNotification(String title, String body) =>
      ReminderSoundPlatform.showBrowserNotification(title, body);
}
