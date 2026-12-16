import 'dart:js_interop';

@JS('JadwalKuAudio')
extension type _JadwalKuAudioJS(JSObject _) implements JSObject {
  external void unlock();
  external void preview(JSString ringtone);
  external void startAlarm(JSString ringtone);
  external void stopAlarm();
  external void requestNotificationPermission();
  external void showBrowserNotification(JSString title, JSString body);
}

@JS('JadwalKuAudio')
external _JadwalKuAudioJS? get _audioBridge;

class ReminderSoundPlatform {
  static void unlock() {
    try {
      _audioBridge?.unlock();
    } catch (_) {}
  }

  static void preview(String ringtone) {
    try {
      _audioBridge?.preview(ringtone.toJS);
    } catch (_) {}
  }

  static void startAlarm(String ringtone) {
    try {
      _audioBridge?.startAlarm(ringtone.toJS);
    } catch (_) {}
  }

  static void stopAlarm() {
    try {
      _audioBridge?.stopAlarm();
    } catch (_) {}
  }

  static void requestNotificationPermission() {
    try {
      _audioBridge?.requestNotificationPermission();
    } catch (_) {}
  }

  static void showBrowserNotification(String title, String body) {
    try {
      _audioBridge?.showBrowserNotification(title.toJS, body.toJS);
    } catch (_) {}
  }
}
