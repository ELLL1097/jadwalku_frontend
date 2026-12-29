import 'package:flutter/material.dart';

import '../services/api_service.dart';
import '../services/reminder_service.dart';
import '../services/reminder_sound.dart';
import 'beranda_screen.dart';
import 'login_screen.dart';

/// Gerbang autentikasi persisten (ala Instagram):
/// - Saat aplikasi dibuka, mengecek token Sanctum tersimpan di perangkat.
/// - Jika valid (atau offline dengan sesi tersimpan), langsung masuk ke Beranda.
/// - Jika tidak ada token atau token ditolak (401), arahkan ke halaman Login.
class AuthGateScreen extends StatefulWidget {
  const AuthGateScreen({super.key});

  @override
  State<AuthGateScreen> createState() => _AuthGateScreenState();
}

class _AuthGateScreenState extends State<AuthGateScreen> {
  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final session = await ApiService.restorePersistentSession();
    if (!mounted) return;

    final userId = int.tryParse('${session?['id']}');
    if (session != null && userId != null) {
      final namaUser = session['name']?.toString().trim().isNotEmpty == true
          ? session['name'].toString()
          : 'Teman';
      ReminderSound.unlock();
      ReminderService.instance.start(userId: userId);

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => BerandaScreen(
            namaUser: namaUser,
            userId: userId,
          ),
        ),
      );
      return;
    }

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset(
              'assets/images/logo_jadwalku.png',
              width: 112,
              height: 112,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 16),
            Text(
              'JadwalKu',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 20),
            const SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            ),
          ],
        ),
      ),
    );
  }
}
