import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jadwal_ku/screens/mingguan_screen.dart';
import 'package:jadwal_ku/services/api_service.dart';
import 'package:jadwal_ku/utils/time_input_formatter.dart';

void main() {
  group('TimeTextInputFormatter', () {
    const formatter = TimeTextInputFormatter();

    TextEditingValue apply(String oldText, String newText) {
      return formatter.formatEditUpdate(
        TextEditingValue(text: oldText),
        TextEditingValue(text: newText),
      );
    }

    test('auto-formats digits to HH:mm and caps at 4 digits', () {
      expect(apply('', '1').text, '1');
      expect(apply('1', '10').text, '10');
      expect(apply('10', '100').text, '10:0');
      expect(apply('10:0', '10:00').text, '10:00');
      expect(apply('', '1000').text, '10:00');
      expect(apply('10:00', '10:009').text, '10:00');
      expect(apply('', '08ab30xyz').text, '08:30');
    });

    test('handles backspace across colon cleanly', () {
      expect(apply('10:', '10').text, '1');
    });

    test('normalizes initial database time strings', () {
      expect(TimeTextInputFormatter.normalizeInitial('08:00:00'), '08:00');
      expect(TimeTextInputFormatter.normalizeInitial('8:05'), '08:05');
      expect(TimeTextInputFormatter.normalizeInitial(''), '');
    });

    test('validates hour 00-23 and minute 00-59', () {
      expect(TimeTextInputFormatter.validate('00:00', 'Jam Mulai'), isNull);
      expect(TimeTextInputFormatter.validate('08:30', 'Jam Mulai'), isNull);
      expect(TimeTextInputFormatter.validate('23:59', 'Jam Mulai'), isNull);
      expect(
        TimeTextInputFormatter.validate('', 'Jam Mulai'),
        isNotNull,
      );
      expect(
        TimeTextInputFormatter.validate('08:3', 'Jam Mulai'),
        isNotNull,
      );
      expect(
        TimeTextInputFormatter.validate('24:00', 'Jam Mulai'),
        isNotNull,
      );
      expect(
        TimeTextInputFormatter.validate('10:60', 'Jam Mulai'),
        isNotNull,
      );
    });
  });

  group('Persistent Auth Token Storage', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await ApiService.clearSessionCookie();
    });

    test('saves, loads, and clears Sanctum auth token', () async {
      expect(await ApiService.loadAuthToken(), isNull);

      await ApiService.saveAuthToken('1|abc123sanctumtoken');
      expect(await ApiService.loadAuthToken(), '1|abc123sanctumtoken');

      await ApiService.clearSessionCookie();
      expect(await ApiService.loadAuthToken(), isNull);
    });
  });

  testWidgets('MingguanScreen displays all 7 days (Senin - Minggu)',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: MingguanScreen(namaUser: 'Iqbal', userId: 1),
      ),
    );
    await tester.pump();

    for (final hari in const [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ]) {
      expect(find.text(hari), findsOneWidget);
    }
  });
}
