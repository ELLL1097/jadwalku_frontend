import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/app_preferences.dart';
import '../services/reminder_service.dart';
import '../widgets/pengaturan_notifikasi_sheet.dart';
import 'beranda_screen.dart';
import 'mingguan_screen.dart';
import 'tambah_jadwal_screen.dart';
import 'kalender_screen.dart';
import 'login_screen.dart';
import 'pusat_bantuan_screen.dart';

class ProfilScreen extends StatefulWidget {
  final String namaUser;
  final int userId;
  final String statusPendidikan;
  final String? jurusan;
  final String tingkat;

  const ProfilScreen({
    super.key,
    this.namaUser = 'ELLL',
    this.userId = 1,
    this.statusPendidikan = 'Mahasiswa',
    this.jurusan,
    this.tingkat = 'Semester 1',
  });

  @override
  State<ProfilScreen> createState() => _ProfilScreenState();
}

class _ProfilScreenState extends State<ProfilScreen> {
  final int _currentIndex = 4;

  late String _nama;
  late String _status;
  String? _jurusan;
  late String _tingkat;

  bool _isDarkMode = AppPreferences.darkMode.value;
  NotifikasiSettings _notifSettings = const NotifikasiSettings(
    enabled: true,
    menitSebelum: 15,
    ulangCount: 2,
    ringtone: 'Chime Soft',
  );

  @override
  void initState() {
    super.initState();
    _nama = widget.namaUser;
    _status = widget.statusPendidikan;
    _jurusan = widget.jurusan;
    _tingkat = widget.tingkat;
    _loadSavedSettings();
  }

  Future<void> _loadSavedSettings() async {
    try {
      final sessionProfile = await ApiService.loadSessionProfile(widget.userId);
      final profile = await AppPreferences.loadProfile(widget.userId);
      final notifications =
          await AppPreferences.loadNotifications(widget.userId);
      if (!mounted) return;

      setState(() {
        _nama = _sessionString(sessionProfile, 'name') ??
            profile?['name'] as String? ??
            _nama;
        _status = _sessionString(sessionProfile, 'status') ??
            profile?['status'] as String? ??
            _status;
        _jurusan = sessionProfile?.containsKey('major') == true
            ? _sessionString(sessionProfile, 'major')
            : profile?['major'] as String?;
        _tingkat = _sessionString(sessionProfile, 'level') ??
            profile?['level'] as String? ??
            _tingkat;
        _isDarkMode = AppPreferences.darkMode.value;
        _notifSettings = notifications;
      });
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat pengaturan profil: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String? _sessionString(Map<String, dynamic>? profile, String key) {
    final value = profile?[key];
    return value is String && value.trim().isNotEmpty ? value : null;
  }

  Future<void> _ubahTema(bool enabled) async {
    try {
      await AppPreferences.setDarkMode(enabled);
      if (!mounted) return;
      setState(() => _isDarkMode = enabled);
    } on Exception catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan tema: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _bukaPengaturanNotifikasi() async {
    final hasil = await showModalBottomSheet<NotifikasiSettings>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => PengaturanNotifikasiSheet(
        initialSettings: _notifSettings,
        isDark: _isDarkMode,
      ),
    );

    if (hasil != null && mounted) {
      try {
        await AppPreferences.saveNotifications(widget.userId, hasil);
        // Sinkronkan juga ke engine pengingat aktif & database Laravel
        await ReminderService.instance.updateSettings(hasil);
        await ApiService.updateProfilUser(widget.userId, {
          'notif_menit': hasil.menitSebelum,
          'notif_ulang': hasil.ulangCount,
          'notif_ringtone': hasil.ringtone,
        });
      } on Exception catch (error) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan notifikasi: $error'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      if (!mounted) return;
      setState(() => _notifSettings = hasil);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            hasil.enabled
                ? 'Notifikasi aktif: ${hasil.menitSebelum} menit (${hasil.ulangCount}x) • ${hasil.ringtone}'
                : 'Notifikasi dimatikan.',
          ),
        ),
      );
    }
  }

  Future<void> _bukaEditProfil() async {
    final namaCtrl = TextEditingController(text: _nama);
    final jurusanCtrl = TextEditingController(text: _jurusan ?? '');
    final tingkatCtrl = TextEditingController(text: _tingkat);
    String statusDipilih = _status == 'Siswa' ? 'Siswa' : 'Mahasiswa';

    final bool? disimpan = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final isSiswa = statusDipilih == 'Siswa';
          return AlertDialog(
            title: const Text('Ubah Profil & Data Kelas'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: namaCtrl,
                    decoration:
                        const InputDecoration(labelText: 'Nama Lengkap'),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: statusDipilih,
                    decoration: const InputDecoration(labelText: 'Status'),
                    items: const [
                      DropdownMenuItem(
                          value: 'Mahasiswa', child: Text('Mahasiswa')),
                      DropdownMenuItem(value: 'Siswa', child: Text('Siswa')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setDialogState(() {
                          statusDipilih = v;
                          if (v == 'Siswa' &&
                              tingkatCtrl.text.startsWith('Semester')) {
                            tingkatCtrl.text = 'Kelas 10';
                          } else if (v == 'Mahasiswa' &&
                              tingkatCtrl.text.startsWith('Kelas')) {
                            tingkatCtrl.text = 'Semester 1';
                          }
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: jurusanCtrl,
                    decoration: InputDecoration(
                      labelText: isSiswa
                          ? 'Jurusan / Peminatan (Opsional untuk SD/SMP)'
                          : 'Jurusan / Program Studi',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: tingkatCtrl,
                    decoration: InputDecoration(
                      labelText: isSiswa ? 'Kelas' : 'Semester',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Batal'),
              ),
              ElevatedButton(
                onPressed: () async {
                  // Kirim update ke backend Laravel (/api/users/{id})
                  final payload = {
                    'name': namaCtrl.text.trim(),
                    'status_pendidikan': statusDipilih,
                    'jurusan': jurusanCtrl.text.trim().isEmpty
                        ? null
                        : jurusanCtrl.text.trim(),
                    'tingkat': tingkatCtrl.text.trim(),
                  };
                  try {
                    final berhasil = await ApiService.updateProfilUser(
                      widget.userId,
                      payload,
                    );
                    if (!berhasil) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Gagal memperbarui profil.'),
                            backgroundColor: Colors.red,
                          ),
                        );
                      }
                      return;
                    }
                    await AppPreferences.saveProfile(
                      userId: widget.userId,
                      name: namaCtrl.text.trim().isEmpty
                          ? _nama
                          : namaCtrl.text.trim(),
                      status: statusDipilih,
                      major: jurusanCtrl.text.trim().isEmpty
                          ? null
                          : jurusanCtrl.text.trim(),
                      level: tingkatCtrl.text.trim().isEmpty
                          ? _tingkat
                          : tingkatCtrl.text.trim(),
                    );
                  } on Exception catch (error) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Gagal memperbarui profil: $error'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                    return;
                  }
                  if (context.mounted) Navigator.pop(context, true);
                },
                child: const Text('Simpan'),
              ),
            ],
          );
        },
      ),
    );

    if (disimpan == true && mounted) {
      setState(() {
        _nama = namaCtrl.text.trim().isEmpty ? _nama : namaCtrl.text.trim();
        _status = statusDipilih;
        _jurusan =
            jurusanCtrl.text.trim().isEmpty ? null : jurusanCtrl.text.trim();
        _tingkat = tingkatCtrl.text.trim().isEmpty
            ? _tingkat
            : tingkatCtrl.text.trim();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Profil berhasil diperbarui!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _bukaBantuanDanMasukan() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PusatBantuanScreen(
          namaUser: _nama,
          userId: widget.userId,
        ),
      ),
    );
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Logout'),
        content: const Text('Keluar dari akun?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              if (!context.mounted) return;
              try {
                ReminderService.instance.stop();
                await ApiService.clearSessionCookie();
              } catch (error) {
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Gagal menghapus sesi pengguna: $error'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }
              if (!context.mounted) return;
              Navigator.pop(context);
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
            child: const Text('Keluar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final bgScaffold = Theme.of(context).scaffoldBackgroundColor;
    final cardColor = colorScheme.surface;
    final textPrimary = colorScheme.onSurface;
    final textSecondary = colorScheme.onSurfaceVariant;

    final String subtitleStatus = (_jurusan != null && _jurusan!.isNotEmpty)
        ? '$_status • $_jurusan'
        : _status;

    return Scaffold(
      backgroundColor: bgScaffold,
      appBar: AppBar(
        title: Text(
          'Profil & Pengaturan',
          style: TextStyle(fontWeight: FontWeight.bold, color: textPrimary),
        ),
        backgroundColor: cardColor,
        iconTheme: IconThemeData(color: textPrimary),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card Informasi Profil Utama
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: colorScheme.primary,
                    child: const Icon(
                      Icons.person,
                      size: 42,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _nama,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitleStatus,
                          style: TextStyle(fontSize: 13, color: textSecondary),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _tingkat,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text(
              'Pengaturan Aplikasi',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textPrimary),
            ),
            const SizedBox(height: 12),

            Container(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.notifications_active_outlined,
                      color: colorScheme.primary,
                    ),
                    title: Text(
                      'Notifikasi',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary),
                    ),
                    subtitle: Text(
                      _notifSettings.enabled
                          ? '${_notifSettings.menitSebelum} menit • Ulang ${_notifSettings.ulangCount}x • ${_notifSettings.ringtone}'
                          : 'Nonaktif',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    trailing: Icon(Icons.chevron_right, color: textSecondary),
                    onTap: _bukaPengaturanNotifikasi,
                  ),
                  Divider(height: 1, color: colorScheme.outlineVariant),
                  SwitchListTile(
                    secondary: Icon(Icons.dark_mode_outlined,
                        color: colorScheme.primary),
                    title: Text(
                      'Tampilan Tema Gelap',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary),
                    ),
                    value: _isDarkMode,
                    onChanged: _ubahTema,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text(
              'Akun & Bantuan',
              style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: textPrimary),
            ),
            const SizedBox(height: 12),

            Container(
              decoration: BoxDecoration(
                color: cardColor,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading:
                        Icon(Icons.edit_outlined, color: colorScheme.primary),
                    title: Text(
                      'Ubah Profil & Data Kelas',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary),
                    ),
                    trailing: Icon(Icons.chevron_right,
                        size: 20, color: textSecondary),
                    onTap: _bukaEditProfil,
                  ),
                  Divider(height: 1, color: colorScheme.outlineVariant),
                  ListTile(
                    leading: Icon(
                      Icons.support_agent_outlined,
                      color: colorScheme.primary,
                    ),
                    title: Text(
                      'Pusat Bantuan',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: textPrimary),
                    ),
                    subtitle: Text(
                      'CS AI Interaktif & Laporkan Kendala',
                      style: TextStyle(fontSize: 12, color: textSecondary),
                    ),
                    trailing: Icon(Icons.chevron_right,
                        size: 20, color: textSecondary),
                    onTap: _bukaBantuanDanMasukan,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              height: 50,
              child: OutlinedButton.icon(
                onPressed: () => _showLogoutDialog(context),
                icon: const Icon(Icons.logout, color: Colors.red),
                label: const Text(
                  'Keluar Dari Akun',
                  style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.red),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.red.shade300),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        backgroundColor: cardColor,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: colorScheme.primary,
        unselectedItemColor: colorScheme.onSurfaceVariant,
        onTap: (index) {
          if (index == _currentIndex) return;

          if (index == 0) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => BerandaScreen(
                  namaUser: _nama,
                  userId: widget.userId,
                ),
              ),
            );
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => MingguanScreen(
                  namaUser: _nama,
                  userId: widget.userId,
                ),
              ),
            );
          } else if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TambahJadwalScreen(
                  namaUser: _nama,
                  userId: widget.userId,
                ),
              ),
            );
          } else if (index == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => KalenderScreen(
                  namaUser: _nama,
                  userId: widget.userId,
                ),
              ),
            );
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Beranda'),
          BottomNavigationBarItem(
              icon: Icon(Icons.view_week), label: 'Mingguan'),
          BottomNavigationBarItem(
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: Colors.blue,
              child: Icon(Icons.add, color: Colors.white, size: 20),
            ),
            label: '',
          ),
          BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today), label: 'Kalender'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}
