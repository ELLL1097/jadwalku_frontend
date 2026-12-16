import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'api_service.dart';
import 'reminder_service.dart';
import 'reminder_sound.dart';

class GoogleAuthService {
  static const _webClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  static const _iosClientId = String.fromEnvironment('GOOGLE_IOS_CLIENT_ID');

  static final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: const ['email'],
    clientId: kIsWeb
        ? (_webClientId.isEmpty ? null : _webClientId)
        : (_iosClientId.isEmpty ? null : _iosClientId),
    serverClientId: kIsWeb || _webClientId.isEmpty ? null : _webClientId,
  );

  static Stream<GoogleSignInAccount?> get onCurrentUserChanged =>
      _googleSignIn.onCurrentUserChanged;

  static Future<Map<String, dynamic>?> signIn() async {
    if (_webClientId.isEmpty) {
      throw Exception(
        'Google Sign-In belum dikonfigurasi. Isi GOOGLE_WEB_CLIENT_ID '
        'saat menjalankan aplikasi.',
      );
    }

    final account = await _googleSignIn.signIn();
    if (account == null) return null;

    return authenticateAccount(account);
  }

  static Future<Map<String, dynamic>> authenticateAccount(
    GoogleSignInAccount account,
  ) async {
    final idToken = (await account.authentication).idToken;
    if (idToken == null || idToken.isEmpty) {
      throw Exception(
        'Token Google tidak tersedia. Periksa konfigurasi OAuth platform ini.',
      );
    }

    final user = await ApiService.loginGoogleUser(idToken);
    final userId = int.tryParse(user['id'].toString());
    if (userId == null) {
      throw Exception('Respons login Google tidak memiliki ID pengguna.');
    }

    await ApiService.saveSessionCookie(user);
    ReminderSound.unlock();
    ReminderService.instance.start(userId: userId);
    return user;
  }
}
