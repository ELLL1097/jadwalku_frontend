import 'dart:async';
import 'package:flutter/material.dart';

import '../widgets/pengaturan_notifikasi_sheet.dart';
import 'api_service.dart';
import 'app_preferences.dart';
import 'reminder_sound.dart';

class ReminderTriggerEvent {
  final String key;
  final Map<String, dynamic> jadwal;
  final DateTime classStart;
  final DateTime triggerTime;
  final int attempt;
  final int totalAttempts;
  final int remainingMinutes;
  final String ringtone;

  const ReminderTriggerEvent({
    required this.key,
    required this.jadwal,
    required this.classStart,
    required this.triggerTime,
    required this.attempt,
    required this.totalAttempts,
    required this.remainingMinutes,
    required this.ringtone,
  });
}

class ReminderService {
  ReminderService._();
  static final ReminderService instance = ReminderService._();

  static const Map<int, String> _weekdayToHari = {
    1: 'senin',
    2: 'selasa',
    3: 'rabu',
    4: 'kamis',
    5: 'jumat',
    6: 'sabtu',
    7: 'minggu',
  };

  GlobalKey<NavigatorState>? _navigatorKey;
  Timer? _tickTimer;
  Timer? _syncTimer;

  int? _activeUserId;
  NotifikasiSettings _settings = const NotifikasiSettings(
    enabled: true,
    menitSebelum: 15,
    ulangCount: 2,
    ringtone: 'Chime Soft',
  );
  List<Map<String, dynamic>> _cachedJadwals = [];
  final Set<String> _firedKeys = <String>{};
  bool _isDialogOpen = false;
  bool _isSyncing = false;

  void attachNavigatorKey(GlobalKey<NavigatorState> key) {
    _navigatorKey = key;
  }

  /// Memulai engine pengingat untuk user yang sedang aktif.
  Future<void> start({required int userId}) async {
    final userChanged = _activeUserId != userId;
    _activeUserId = userId;
    if (userChanged) {
      _firedKeys.clear();
    }

    ReminderSound.unlock();
    _settings = await AppPreferences.loadNotifications(userId);
    if (_settings.enabled) {
      ReminderSound.requestNotificationPermission();
    }

    await refreshSchedulesNow();

    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(
      const Duration(seconds: 1),
      (_) => _evaluateNow(),
    );

    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(
      const Duration(seconds: 30),
      (_) => refreshSchedulesNow(),
    );

    // Cek langsung sekali setelah data dimuat
    _evaluateNow();
  }

  void stop() {
    _tickTimer?.cancel();
    _tickTimer = null;
    _syncTimer?.cancel();
    _syncTimer = null;
    _activeUserId = null;
    _cachedJadwals = [];
    _firedKeys.clear();
    ReminderSound.stopAlarm();
  }

  /// Dipanggil saat user menyimpan pengaturan notifikasi baru.
  Future<void> updateSettings(NotifikasiSettings newSettings) async {
    _settings = newSettings;
    // Reset riwayat pemicu agar perubahan menit/pengulangan langsung berlaku
    _firedKeys.clear();
    ReminderSound.unlock();
    if (newSettings.enabled) {
      ReminderSound.requestNotificationPermission();
    } else {
      ReminderSound.stopAlarm();
    }
    await refreshSchedulesNow();
    _evaluateNow();
  }

  /// Dipanggil saat jadwal ditambah, diedit, atau dihapus.
  Future<void> refreshSchedulesNow() async {
    final uid = _activeUserId;
    if (uid == null || _isSyncing) return;
    _isSyncing = true;
    try {
      final rawList = await ApiService.getJadwals();
      _cachedJadwals = rawList
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((item) => item['user_id']?.toString() == uid.toString())
          .toList();
    } catch (_) {
      // Pertahankan cache terakhir jika request gagal sementara
    } finally {
      _isSyncing = false;
    }
  }

  /// Simulasikan pengingat langsung (untuk tombol uji di Pengaturan Notifikasi).
  void triggerTestReminder({
    required NotifikasiSettings settings,
    String namaMapel = 'Contoh: Pemrograman Berorientasi Objek (PBO)',
    String jamMulai = '08:00',
    String jamSelesai = '09:40',
    String ruangan = 'Lab Komputer 1',
    String pengajar = 'Dosen Pengampu',
  }) {
    final now = DateTime.now();
    final event = ReminderTriggerEvent(
      key: 'test_${now.millisecondsSinceEpoch}',
      jadwal: {
        'id': 0,
        'nama_mapel': namaMapel,
        'jam_mulai': jamMulai,
        'jam_selesai': jamSelesai,
        'ruangan': ruangan,
        'pengajar': pengajar,
      },
      classStart: now.add(Duration(minutes: settings.menitSebelum)),
      triggerTime: now,
      attempt: 1,
      totalAttempts: settings.ulangCount,
      remainingMinutes: settings.menitSebelum,
      ringtone: settings.ringtone,
    );
    _fireEvent(event);
  }

  /// Parse string jam fleksibel: "08:00", "8:00", "08:00:00", "08.00"
  static TimeOfDay? parseJam(String? raw) {
    if (raw == null) return null;
    final cleaned = raw.trim().replaceAll('.', ':');
    final parts = cleaned.split(':');
    if (parts.length < 2) return null;
    final hour = int.tryParse(parts[0].trim());
    final minute = int.tryParse(parts[1].trim());
    if (hour == null || minute == null) return null;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) return null;
    return TimeOfDay(hour: hour, minute: minute);
  }

  /// Hitung semua timestamp pemicu untuk 1 jadwal pada tanggal tertentu.
  /// Contoh: jam 08:00, menitSebelum=10, ulangCount=2 -> 07:50:00 dan 07:55:00.
  static List<DateTime> computeTriggerTimes(
    DateTime classStart,
    NotifikasiSettings settings,
  ) {
    final menit = settings.menitSebelum.clamp(1, 60);
    final ulang = settings.ulangCount.clamp(1, 5);
    final totalSeconds = menit * 60;
    final List<DateTime> results = [];

    for (int i = 0; i < ulang; i++) {
      final offsetSeconds = ((totalSeconds * (ulang - i)) / ulang).round();
      results.add(classStart.subtract(Duration(seconds: offsetSeconds)));
    }
    return results;
  }

  /// Fungsi murni (mudah dites unit test) untuk mencari pengingat yang jatuh tempo saat `now`.
  static List<ReminderTriggerEvent> findDueReminders({
    required DateTime now,
    required List<Map<String, dynamic>> jadwals,
    required NotifikasiSettings settings,
    required Set<String> firedKeys,
    int windowSeconds = 55,
  }) {
    if (!settings.enabled) return const [];

    final todayName = _weekdayToHari[now.weekday] ?? '';
    final dateKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final List<ReminderTriggerEvent> due = [];

    for (final item in jadwals) {
      final rawHari = (item['hari'] ?? '').toString().trim().toLowerCase();
      final matchDay = rawHari == todayName ||
          (todayName == 'jumat' && rawHari == "jum'at");
      if (!matchDay) continue;

      final jamMulaiStr = (item['jam_mulai'] ?? '').toString();
      final parsedTime = parseJam(jamMulaiStr);
      if (parsedTime == null) continue;

      final classStart = DateTime(
        now.year,
        now.month,
        now.day,
        parsedTime.hour,
        parsedTime.minute,
      );

      final triggers = computeTriggerTimes(classStart, settings);
      final jadwalId = item['id']?.toString() ?? item['nama_mapel']?.toString() ?? 'x';

      for (int i = 0; i < triggers.length; i++) {
        final triggerTime = triggers[i];
        final diffSeconds = now.difference(triggerTime).inSeconds;

        // Jatuh tempo jika sudah melewati waktu pemicu & masih dalam jendela 55 detik
        if (diffSeconds >= 0 && diffSeconds <= windowSeconds) {
          final key =
              '$dateKey|$jadwalId|$i|${settings.menitSebelum}|${settings.ulangCount}|$jamMulaiStr';
          if (firedKeys.contains(key)) continue;

          final remainingMin =
              ((classStart.difference(triggerTime).inSeconds) / 60).ceil();

          due.add(
            ReminderTriggerEvent(
              key: key,
              jadwal: item,
              classStart: classStart,
              triggerTime: triggerTime,
              attempt: i + 1,
              totalAttempts: triggers.length,
              remainingMinutes: remainingMin < 1 ? 1 : remainingMin,
              ringtone: settings.ringtone,
            ),
          );
        }
      }
    }

    return due;
  }

  void _evaluateNow() {
    if (_activeUserId == null || !_settings.enabled || _cachedJadwals.isEmpty) {
      return;
    }

    final now = DateTime.now();
    final dueEvents = findDueReminders(
      now: now,
      jadwals: _cachedJadwals,
      settings: _settings,
      firedKeys: _firedKeys,
    );

    for (final event in dueEvents) {
      _firedKeys.add(event.key);
      _fireEvent(event);
    }
  }

  void _fireEvent(ReminderTriggerEvent event) {
    final mapel = (event.jadwal['nama_mapel'] ?? 'Jadwal Kuliah').toString();
    final jamMulai = (event.jadwal['jam_mulai'] ?? '-').toString();
    final jamSelesai = (event.jadwal['jam_selesai'] ?? '-').toString();
    final ruangan = (event.jadwal['ruangan'] ?? '-').toString();
    final pengajar = (event.jadwal['pengajar'] ?? 'Belum diatur').toString();

    // 1. Bunyikan nada dering alarm!
    ReminderSound.startAlarm(event.ringtone);

    // 2. Kirim Browser Desktop Notification (jika diizinkan Chrome)
    ReminderSound.showBrowserNotification(
      'Pengingat Jadwal: $mapel',
      'Mulai dalam ${event.remainingMinutes} menit ($jamMulai - $jamSelesai) • Ruang $ruangan',
    );

    // 3. Tampilkan Popup Alarm di atas halaman manapun yang sedang dibuka
    final navState = _navigatorKey?.currentState;
    final ctx = navState?.overlay?.context ?? _navigatorKey?.currentContext;
    if (ctx == null || _isDialogOpen) return;

    _isDialogOpen = true;
    showDialog<void>(
      context: ctx,
      barrierDismissible: false,
      builder: (dialogCtx) {
        final colorScheme = Theme.of(dialogCtx).colorScheme;
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
          contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.withValues(alpha: 0.35),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: Colors.white,
                  size: 38,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: Colors.amber.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Pengingat ${event.attempt}/${event.totalAttempts} • ${event.remainingMinutes} menit lagi',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.amber.shade900,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                mapel,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.6,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    _infoRow(Icons.access_time_rounded, '$jamMulai - $jamSelesai'),
                    const SizedBox(height: 6),
                    _infoRow(Icons.location_on_outlined, ruangan),
                    const SizedBox(height: 6),
                    _infoRow(Icons.person_outline, pengajar),
                    const SizedBox(height: 6),
                    _infoRow(Icons.music_note_rounded, 'Nada: ${event.ringtone}'),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: () {
                    ReminderSound.stopAlarm();
                    Navigator.of(dialogCtx).pop();
                  },
                  icon: const Icon(Icons.alarm_off_rounded, color: Colors.white),
                  label: const Text(
                    'Matikan Pengingat',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue.shade600,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ).whenComplete(() {
      _isDialogOpen = false;
      ReminderSound.stopAlarm();
    });
  }

  Widget _infoRow(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.blue.shade600),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}
