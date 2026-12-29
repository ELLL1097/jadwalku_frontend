import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // - Local Dev: --dart-define=API_BASE_URL=http://127.0.0.1:8000/api
  // - HP Asli (WiFi sama dengan Laptop): --dart-define=API_BASE_URL=http://IP_LAPTOP:8000/api
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api-jadwalku.inusia.tech/api',
  );
  static const String _sessionKey = 'jadwalku_user_session';
  static const String _tokenKey = 'jadwalku_auth_token';

  static Map<String, dynamic>? _memorySession;
  static String? _memoryToken;

  static Future<Map<String, String>> _headers({bool jsonBody = true}) async {
    final headers = <String, String>{
      'Accept': 'application/json',
    };
    if (jsonBody) {
      headers['Content-Type'] = 'application/json';
    }
    final token = await loadAuthToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  // Simpan token Sanctum secara persisten di perangkat
  static Future<void> saveAuthToken(String token) async {
    final trimmed = token.trim();
    if (trimmed.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(_tokenKey, trimmed);
    if (!saved) {
      throw StateError('Gagal menyimpan token autentikasi.');
    }
    _memoryToken = trimmed;
  }

  // Ambil token Sanctum yang tersimpan
  static Future<String?> loadAuthToken() async {
    if (_memoryToken != null && _memoryToken!.isNotEmpty) {
      return _memoryToken;
    }
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(_tokenKey);
    if (stored != null && stored.isNotEmpty) {
      _memoryToken = stored;
      return stored;
    }
    return null;
  }

  // Hapus token Sanctum dari penyimpanan lokal
  static Future<void> clearAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    _memoryToken = null;
  }

  // 1. Ambil Semua Jadwal (GET)
  static Future<List<dynamic>> getJadwals() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/jadwals'),
        headers: await _headers(jsonBody: false),
      );
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        return data['data'] ?? [];
      } else {
        throw Exception('Gagal memuat data jadwal');
      }
    } catch (e) {
      debugPrint('Error: $e');
      return [];
    }
  }

  // 2. Tambah Jadwal Baru (POST)
  static Future<bool> tambahJadwal(Map<String, dynamic> jadwalData) async {
    return createJadwal(jadwalData);
  }

  // 3. Fungsi Login ke Backend Laravel (menyimpan Sanctum token otomatis)
  static Future<Map<String, dynamic>?> loginUser(
      String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      );

      final data = jsonDecode(response.body);
      if (response.statusCode == 200 &&
          data is Map<String, dynamic> &&
          data['success'] == true &&
          data['data'] is Map) {
        final token = data['token']?.toString();
        if (token != null && token.isNotEmpty) {
          await saveAuthToken(token);
        }
        return Map<String, dynamic>.from(data['data'] as Map);
      } else {
        return null;
      }
    } catch (e) {
      debugPrint('Error Login: $e');
      return null;
    }
  }

  static Future<void> sendPasswordResetCode(String email) async {
    await _postPasswordReset('forgot-password', {'email': email});
  }

  static Future<void> verifyPasswordResetCode(String email, String code) async {
    await _postPasswordReset('verify-reset-code', {
      'email': email,
      'code': code,
    });
  }

  static Future<void> resetPassword({
    required String email,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _postPasswordReset('reset-password', {
      'email': email,
      'code': code,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });
  }

  static Future<void> _postPasswordReset(
    String endpoint,
    Map<String, String> payload,
  ) async {
    late http.Response response;
    try {
      response = await http
          .post(
            Uri.parse('$baseUrl/$endpoint'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode(payload),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw Exception(
          'Tidak dapat menghubungi server. Periksa koneksi internet.');
    }

    final decoded = jsonDecode(response.body);
    if (response.statusCode >= 200 &&
        response.statusCode < 300 &&
        decoded is Map<String, dynamic> &&
        decoded['success'] == true) {
      return;
    }

    if (decoded is Map<String, dynamic>) {
      final errors = decoded['errors'];
      if (errors is Map) {
        for (final value in errors.values) {
          if (value is List && value.isNotEmpty) {
            throw Exception(value.first.toString());
          }
        }
      }
      final message = decoded['message']?.toString();
      if (message != null && message.isNotEmpty) {
        throw Exception(message);
      }
    }

    throw Exception('Permintaan gagal. Silakan coba kembali.');
  }

  /// Validasi sesi persisten saat aplikasi dibuka kembali (GET /api/me).
  /// - Jika server mengembalikan 200: update cache lokal & kembalikan data user.
  /// - Jika server mengembalikan 401/403: hapus token & sesi (kembali ke Login).
  /// - Jika offline / error jaringan: tetap pakai cache lokal selama token masih ada.
  static Future<Map<String, dynamic>?> restorePersistentSession() async {
    final token = await loadAuthToken();
    final cachedSession = await loadSessionCookie();

    if (token == null || token.isEmpty) {
      return null;
    }

    try {
      final response = await http.get(
        Uri.parse('$baseUrl/me'),
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> &&
            decoded['success'] == true &&
            decoded['data'] is Map) {
          final freshUser = Map<String, dynamic>.from(decoded['data'] as Map);
          await saveSessionCookie(freshUser);
          return freshUser;
        }
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        await clearSessionCookie();
        return null;
      }

      // Error server sementara (misal 5xx): jangan keluarkan user secara paksa
      return cachedSession;
    } catch (e) {
      debugPrint('Info: Offline / gagal cek /api/me, memakai sesi cache: $e');
      return cachedSession;
    }
  }

  /// Logout dari backend Laravel (hapus token Sanctum di server) lalu bersihkan sesi lokal.
  static Future<void> logoutUser() async {
    final token = await loadAuthToken();
    if (token != null && token.isNotEmpty) {
      try {
        await http.post(
          Uri.parse('$baseUrl/logout'),
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer $token',
          },
        ).timeout(const Duration(seconds: 8));
      } catch (e) {
        debugPrint('Info: Logout server dilewati (offline/error): $e');
      }
    }
    await clearSessionCookie();
  }

  // 4. Fungsi Registrasi Akun Baru ke Backend Laravel
  static Future<bool> registerUser(Map<String, dynamic> payload) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/register'),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode(payload),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Error Register: $e');
      return false;
    }
  }

  // Tambah jadwal baru (POST /api/jadwals)
  static Future<bool> createJadwal(Map<String, dynamic> payload) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/jadwals'),
        headers: await _headers(),
        body: jsonEncode(payload),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('Error Create Jadwal: $e');
      return false;
    }
  }

  // Update jadwal yang sudah ada (PUT /api/jadwals/{id})
  static Future<bool> updateJadwal(int id, Map<String, dynamic> payload) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/jadwals/$id'),
        headers: await _headers(),
        body: jsonEncode(payload),
      );
      return response.statusCode == 200;
    } catch (e) {
      debugPrint('Error Update Jadwal: $e');
      return false;
    }
  }

  // Hapus jadwal permanen (DELETE /api/jadwals/{id})
  static Future<bool> deleteJadwal(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/jadwals/$id'),
        headers: await _headers(),
      );
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      debugPrint('Error Delete Jadwal: $e');
      return false;
    }
  }

  // Update profil & pengaturan user (PUT /api/users/{id})
  static Future<bool> updateProfilUser(
    int userId,
    Map<String, dynamic> payload,
  ) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/users/$userId'),
        headers: await _headers(),
        body: jsonEncode(payload),
      );
      if (response.statusCode == 200 || response.statusCode == 204) {
        final current = await loadSessionCookie();
        if (current != null) {
          final updated = {...current, ...payload};
          await saveSessionCookie(updated);
        }
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error Update Profil: $e');
      return false;
    }
  }

  // Kirim masukan / kendala ke email pengembang (POST /api/feedback)
  static Future<bool> kirimMasukan({
    required int userId,
    required String namaUser,
    required String pesan,
  }) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/feedback'),
        headers: await _headers(),
        body: jsonEncode({
          'user_id': userId,
          'nama_user': namaUser,
          'pesan': pesan,
        }),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      debugPrint('Error Kirim Masukan: $e');
      return false;
    }
  }

  // Ambil alur Pusat Bantuan dari backend Laravel (GET /api/help-center/flows)
  static Future<Map<String, dynamic>?> getHelpCenterFlows() async {
    try {
      final response = await http
          .get(
            Uri.parse('$baseUrl/help-center/flows'),
            headers: await _headers(jsonBody: false),
          )
          .timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> &&
            decoded['success'] == true &&
            decoded['data'] is Map) {
          return Map<String, dynamic>.from(decoded['data'] as Map);
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error Get Help Center Flows: $e');
      return null;
    }
  }

  // Kirim laporan Pusat Bantuan ke backend & email pengembang (POST /api/help-center/ticket)
  static Future<Map<String, dynamic>?> submitHelpCenterTicket({
    required int userId,
    required String namaUser,
    String? emailUser,
    required String kategori,
    required String subKategori,
    required List<Map<String, String>> riwayatChat,
    required String deskripsiMasalah,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/help-center/ticket'),
            headers: await _headers(),
            body: jsonEncode({
              'user_id': userId,
              'nama_user': namaUser,
              'email_user': (emailUser != null && emailUser.trim().isNotEmpty)
                  ? emailUser.trim()
                  : null,
              'kategori': kategori,
              'sub_kategori': subKategori,
              'riwayat_chat': riwayatChat,
              'deskripsi_masalah': deskripsiMasalah,
            }),
          )
          .timeout(const Duration(seconds: 15));

      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
      return null;
    } catch (e) {
      debugPrint('Error Submit Help Center Ticket: $e');
      return null;
    }
  }

  // Kirim pertanyaan ke Chatbot AI JadwalKu (POST /api/chatbot/ask)
  static Future<Map<String, dynamic>?> askChatbot({
    required int userId,
    required String message,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('$baseUrl/chatbot/ask'),
            headers: await _headers(),
            body: jsonEncode({
              'user_id': userId,
              'message': message,
            }),
          )
          .timeout(const Duration(seconds: 12));

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> &&
            decoded['success'] == true &&
            decoded['data'] is Map) {
          return Map<String, dynamic>.from(decoded['data'] as Map);
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error Ask Chatbot: $e');
      return null;
    }
  }

  // Simpan sesi/cookie ke perangkat saat login
  static Future<void> saveSessionCookie(Map<String, dynamic> userData) async {
    final encoded = jsonEncode(userData);
    final prefs = await SharedPreferences.getInstance();
    final saved = await prefs.setString(_sessionKey, encoded);
    if (!saved) {
      throw StateError('Gagal menyimpan sesi pengguna.');
    }
    _memorySession = Map<String, dynamic>.from(userData);
  }

  // Ambil sesi/cookie yang tersimpan
  static Future<Map<String, dynamic>?> loadSessionCookie() async {
    if (_memorySession != null) {
      return Map<String, dynamic>.from(_memorySession!);
    }

    final prefs = await SharedPreferences.getInstance();
    final rawJson = prefs.getString(_sessionKey);

    if (rawJson != null && rawJson.isNotEmpty) {
      final decoded = jsonDecode(rawJson);
      if (decoded is Map) {
        _memorySession = Map<String, dynamic>.from(decoded);
        return Map<String, dynamic>.from(_memorySession!);
      }
    }

    return null;
  }

  static Future<Map<String, dynamic>?> loadSessionProfile(int userId) async {
    final session = await loadSessionCookie();
    if (int.tryParse('${session?['id']}') != userId) return null;

    final profile = <String, dynamic>{};
    if (session!.containsKey('name')) profile['name'] = session['name'];
    if (session.containsKey('status_pendidikan')) {
      profile['status'] = session['status_pendidikan'];
    }
    if (session.containsKey('jurusan')) profile['major'] = session['jurusan'];
    if (session.containsKey('tingkat')) profile['level'] = session['tingkat'];
    return profile;
  }

  // Hapus semua sesi, token Sanctum & cookie saat logout
  static Future<void> clearSessionCookie() async {
    final prefs = await SharedPreferences.getInstance();
    final removed = await prefs.remove(_sessionKey);
    if (!removed && prefs.containsKey(_sessionKey)) {
      throw StateError('Gagal menghapus sesi pengguna.');
    }
    await prefs.remove(_tokenKey);
    _memorySession = null;
    _memoryToken = null;
  }
}
