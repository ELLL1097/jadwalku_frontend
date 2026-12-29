// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:jadwal_ku/main.dart';
import 'package:jadwal_ku/services/api_service.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await ApiService.clearSessionCookie();
  });

  testWidgets('Login screen displays on app launch when logged out',
      (WidgetTester tester) async {
    await tester.pumpWidget(const JadwalKuApp());
    await tester.pumpAndSettle();

    expect(find.text('JadwalKu'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Lupa Password?'), findsOneWidget);
  });

  testWidgets('Forgot password starts at the registered email step',
      (WidgetTester tester) async {
    await tester.pumpWidget(const JadwalKuApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lupa Password?'));
    await tester.pumpAndSettle();

    expect(find.text('Email terdaftar'), findsOneWidget);
    expect(find.text('Kirim Kode'), findsOneWidget);
  });
}
