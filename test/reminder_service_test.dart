import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:jadwal_ku/screens/chatbot_screen.dart';
import 'package:jadwal_ku/services/reminder_service.dart';
import 'package:jadwal_ku/widgets/pengaturan_notifikasi_sheet.dart';

void main() {
  group('ReminderService', () {
    test('parses jam_mulai formats flexibly', () {
      expect(ReminderService.parseJam('08:00'), const TimeOfDay(hour: 8, minute: 0));
      expect(ReminderService.parseJam('8:05'), const TimeOfDay(hour: 8, minute: 5));
      expect(ReminderService.parseJam('08:00:00'), const TimeOfDay(hour: 8, minute: 0));
      expect(ReminderService.parseJam('08.30'), const TimeOfDay(hour: 8, minute: 30));
      expect(ReminderService.parseJam('invalid'), isNull);
    });

    test('triggers PBO Senin 08:00 at 07:50 and 07:55 when set 10 min before (2x)', () {
      // 2026-12-14 adalah hari Senin (weekday == 1)
      final jadwals = [
        {
          'id': 10,
          'user_id': 1,
          'hari': 'Senin',
          'nama_mapel': 'PBO',
          'jam_mulai': '08:00',
          'jam_selesai': '09:40',
          'ruangan': 'Lab 1',
          'pengajar': 'Pak Budi',
        },
      ];
      const settings = NotifikasiSettings(
        enabled: true,
        menitSebelum: 10,
        ulangCount: 2,
        ringtone: 'Bell Crisp',
      );
      final fired = <String>{};

      // Jam 07:48 -> belum waktunya
      final at0748 = ReminderService.findDueReminders(
        now: DateTime(2026, 12, 14, 7, 48, 0),
        jadwals: jadwals,
        settings: settings,
        firedKeys: fired,
      );
      expect(at0748, isEmpty);

      // Jam 07:50:00 -> pengingat pertama (1/2) HARUS aktif!
      final at0750 = ReminderService.findDueReminders(
        now: DateTime(2026, 12, 14, 7, 50, 0),
        jadwals: jadwals,
        settings: settings,
        firedKeys: fired,
      );
      expect(at0750.length, 1);
      expect(at0750.first.jadwal['nama_mapel'], 'PBO');
      expect(at0750.first.attempt, 1);
      expect(at0750.first.totalAttempts, 2);
      expect(at0750.first.remainingMinutes, 10);
      expect(at0750.first.ringtone, 'Bell Crisp');
      fired.add(at0750.first.key);

      // 10 detik kemudian tidak memicu ulang event yang sama
      final at075010 = ReminderService.findDueReminders(
        now: DateTime(2026, 12, 14, 7, 50, 10),
        jadwals: jadwals,
        settings: settings,
        firedKeys: fired,
      );
      expect(at075010, isEmpty);

      // Jam 07:55:00 -> pengingat kedua (2/2) HARUS aktif!
      final at0755 = ReminderService.findDueReminders(
        now: DateTime(2026, 12, 14, 7, 55, 0),
        jadwals: jadwals,
        settings: settings,
        firedKeys: fired,
      );
      expect(at0755.length, 1);
      expect(at0755.first.attempt, 2);
      expect(at0755.first.remainingMinutes, 5);
    });

    test('does not trigger when notifications are disabled', () {
      final jadwals = [
        {
          'id': 10,
          'user_id': 1,
          'hari': 'Senin',
          'nama_mapel': 'PBO',
          'jam_mulai': '08:00',
        },
      ];
      const settings = NotifikasiSettings(
        enabled: false,
        menitSebelum: 10,
        ulangCount: 1,
        ringtone: 'Chime Soft',
      );
      final due = ReminderService.findDueReminders(
        now: DateTime(2026, 12, 14, 7, 50, 0),
        jadwals: jadwals,
        settings: settings,
        firedKeys: <String>{},
      );
      expect(due, isEmpty);
    });
  });

  testWidgets('ChatbotScreen shows initial empty prompt', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChatbotScreen(namaUser: 'Iqbal', userId: 1),
      ),
    );

    expect(find.text('Apa yang ingin anda tanyakan?'), findsOneWidget);
    expect(find.text('JadwalKu AI'), findsOneWidget);
    expect(find.byIcon(Icons.alarm_rounded), findsWidgets);
  });
}
