import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  // - Flutter Web / Emulator Android Studio: 'http://127.0.0.1:8000/api'
  // - HP Asli (WiFi sama dengan Laptop): 'http://IP_LAPTOP:8000/api'
  ststatic const String baseUrl = 'https://api-jadwalku.inusia.tech/api';
  static const String _sessionKey = 'jadwalku_user_session';

  static Map<String, dynamic>? _memorySession;

  // 1. Ambil Semua Jadwal (GET)
  static Future<List<dynamic>> getJadwals() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/jadwals'));
      if (response.statusCode == 200) {
        var data = jsonDecode(response.body);
        return data['data'] ?? [];
      } else {
        throw Exception('Gagal memuat data jadwal');
      }
    } catch (e) {
      print('Error: $e');
      return [];
    }
  }

  // 2. Tambah Jadwal Baru (POST)
  static Future<bool> tambahJadwal(Map<String, dynamic> jadwalData) async {
    return createJadwal(jadwalData);
  }

  // 3. Fungsi Login ke Backend Laravel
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
        return Map<String, dynamic>.from(data['data'] as Map);
      } else {
        return null;
      }
    } catch (e) {
      print('Error Login: $e');
      return null;
    }
  }

  static Future<Map<String, dynamic>> loginGoogleUser(String idToken) async {
    final response = await http
        .post(
          Uri.parse('$baseUrl/google-login'),
          headers: {
            "Content-Type": "application/json",
            "Accept": "application/json",
          },
          body: jsonEncode({'id_token': idToken}),
        )
        .timeout(const Duration(seconds: 15));

    final decoded = jsonDecode(response.body);
    if (response.statusCode == 200 &&
        decoded is Map<String, dynamic> &&
        decoded['success'] == true &&
        decoded['data'] is Map) {
      return Map<String, dynamic>.from(decoded['data'] as Map);
    }

    final message =
        decoded is Map<String, dynamic> ? decoded['message']?.toString() : null;
    throw Exception(
      message?.isNotEmpty == true
          ? message
          : 'Autentikasi Google gagal. Silakan coba lagi.',
    );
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
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode(payload),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Error Create Jadwal: $e');
      return false;
    }
  }

  // Update jadwal yang sudah ada (PUT /api/jadwals/{id})
  static Future<bool> updateJadwal(int id, Map<String, dynamic> payload) async {
    try {
      final response = await http.put(
        Uri.parse('$baseUrl/jadwals/$id'),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode(payload),
      );
      return response.statusCode == 200;
    } catch (e) {
      print('Error Update Jadwal: $e');
      return false;
    }
  }

  // Hapus jadwal permanen (DELETE /api/jadwals/{id})
  static Future<bool> deleteJadwal(int id) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/jadwals/$id'),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
      );
      return response.statusCode == 200 || response.statusCode == 204;
    } catch (e) {
      print('Error Delete Jadwal: $e');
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
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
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
      print('Error Update Profil: $e');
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
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode({
          'user_id': userId,
          'nama_user': namaUser,
          'pesan': pesan,
        }),
      );
      return response.statusCode == 200 || response.statusCode == 201;
    } catch (e) {
      print('Error Kirim Masukan: $e');
      return false;
    }
  }

  // Ambil alur Pusat Bantuan dari backend Laravel (GET /api/help-center/flows)
  static Future<Map<String, dynamic>?> getHelpCenterFlows() async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/help-center/flows'),
        headers: {"Accept": "application/json"},
      ).timeout(const Duration(seconds: 6));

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
            headers: {
              "Content-Type": "application/json",
              "Accept": "application/json",
            },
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
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          decoded is Map<String, dynamic> &&
          decoded['success'] == true) {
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
            headers: {
              "Content-Type": "application/json",
              "Accept": "application/json",
            },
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

  // Hapus semua sesi & cookie saat logout
  static Future<void> clearSessionCookie() async {
    final prefs = await SharedPreferences.getInstance();
    final removed = await prefs.remove(_sessionKey);
    if (!removed && prefs.containsKey(_sessionKey)) {
      throw StateError('Gagal menghapus sesi pengguna.');
    }
    _memorySession = null;
  }
}
