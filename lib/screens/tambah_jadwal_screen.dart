import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../services/reminder_service.dart';
import '../widgets/form_jadwal_dialog.dart';
import 'beranda_screen.dart';
import 'mingguan_screen.dart';
import 'kalender_screen.dart';
import 'profile_screen.dart';

class TambahJadwalScreen extends StatefulWidget {
  final String namaUser;
  final int userId;

  const TambahJadwalScreen({
    super.key,
    this.namaUser = 'ELLL',
    this.userId = 1,
  });

  @override
  State<TambahJadwalScreen> createState() => _TambahJadwalScreenState();
}

class _TambahJadwalScreenState extends State<TambahJadwalScreen> {
  final int _currentIndex = 2;
  late Future<List<dynamic>> _futureJadwals;

  static const Map<String, int> _urutanHari = {
    'senin': 1,
    'selasa': 2,
    'rabu': 3,
    'kamis': 4,
    'jumat': 5,
    "jum'at": 5,
    'sabtu': 6,
    'minggu': 7,
  };

  int _jamKeMenit(String? jam) {
    if (jam == null || jam.isEmpty) return 9999;
    final parts = jam.trim().split(':');
    if (parts.length < 2) return 9999;
    final h = int.tryParse(parts[0]) ?? 99;
    final m = int.tryParse(parts[1]) ?? 0;
    return (h * 60) + m;
  }

  List<dynamic> _sortJadwals(List<dynamic> list) {
    final sorted = List<dynamic>.from(list);
    sorted.sort((a, b) {
      final mapA = a as Map<String, dynamic>;
      final mapB = b as Map<String, dynamic>;

      final hariA = (mapA['hari'] ?? '').toString().trim().toLowerCase();
      final hariB = (mapB['hari'] ?? '').toString().trim().toLowerCase();

      final rankA = _urutanHari[hariA] ?? 99;
      final rankB = _urutanHari[hariB] ?? 99;

      if (rankA != rankB) {
        return rankA.compareTo(rankB);
      }

      return _jamKeMenit(mapA['jam_mulai']?.toString())
          .compareTo(_jamKeMenit(mapB['jam_mulai']?.toString()));
    });
    return sorted;
  }

  @override
  void initState() {
    super.initState();
    _refreshJadwals();
  }

  void _refreshJadwals() {
    setState(() {
      _futureJadwals = ApiService.getJadwals();
    });
  }

  Future<void> _bukaForm({Map<String, dynamic>? jadwalLama}) async {
    final bool? tersimpan = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => FormJadwalDialog(
        userId: widget.userId,
        jadwalLama: jadwalLama,
      ),
    );

    if (tersimpan == true && mounted) {
      _refreshJadwals();
      ReminderService.instance.refreshSchedulesNow();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            jadwalLama == null
                ? 'Jadwal baru berhasil ditambahkan!'
                : 'Jadwal berhasil diperbarui!',
          ),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Future<void> _konfirmasiHapus(Map<String, dynamic> item) async {
    final bool? yakin = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Hapus'),
        content: Text(
          'Yakin menghapus jadwal "${item['nama_mapel'] ?? ''}"? Data akan terhapus permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (yakin == true) {
      final int id = int.parse(item['id'].toString());
      final bool berhasil = await ApiService.deleteJadwal(id);
      if (!mounted) return;

      if (berhasil) {
        _refreshJadwals();
        ReminderService.instance.refreshSchedulesNow();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Jadwal berhasil dihapus permanen.'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal menghapus jadwal.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildScheduleCard(
    Map<String, dynamic> item,
    ColorScheme colorScheme,
  ) {
    final namaMapel = item['nama_mapel']?.toString() ?? 'Jadwal';
    final hari = item['hari']?.toString() ?? '-';
    final jamMulai = item['jam_mulai']?.toString() ?? '-';
    final jamSelesai = item['jam_selesai']?.toString() ?? '-';
    final ruangan = item['ruangan']?.toString() ?? '-';
    final pengajar = item['pengajar']?.toString() ?? 'Belum diatur';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 5,
                height: 42,
                decoration: BoxDecoration(
                  color: colorScheme.primary,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      namaMapel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      pengajar,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colorScheme.onSurfaceVariant,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Tindakan jadwal',
                icon: Icon(
                  Icons.more_horiz,
                  color: colorScheme.onSurfaceVariant,
                ),
                onSelected: (value) {
                  if (value == 'edit') {
                    _bukaForm(jadwalLama: item);
                  } else if (value == 'hapus') {
                    _konfirmasiHapus(item);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit_outlined, size: 18),
                        SizedBox(width: 8),
                        Text('Edit'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'hapus',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete_outline,
                          size: 18,
                          color: Colors.red,
                        ),
                        SizedBox(width: 8),
                        Text(
                          'Hapus',
                          style: TextStyle(color: Colors.red),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildInfoChip(
                colorScheme,
                Icons.calendar_today_outlined,
                hari,
              ),
              _buildInfoChip(
                colorScheme,
                Icons.schedule_rounded,
                '$jamMulai - $jamSelesai',
              ),
              _buildInfoChip(
                colorScheme,
                Icons.location_on_outlined,
                ruangan,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChip(
    ColorScheme colorScheme,
    IconData icon,
    String label,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: colorScheme.primary),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: colorScheme.onSurfaceVariant,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Kelola Jadwal (${widget.namaUser})',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        backgroundColor: colorScheme.surface,
        elevation: 0,
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _futureJadwals,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Gagal memuat data: ${snapshot.error}'));
          }

          final List<dynamic> allData = snapshot.data ?? [];
          final List<dynamic> userJadwals = _sortJadwals(
            allData
                .where((item) =>
                    item['user_id'].toString() == widget.userId.toString())
                .toList(),
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.all(12),
                  child: userJadwals.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Text(
                            'Belum ada jadwal. Tambahkan kelas pertamamu!',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        )
                      : Column(
                          children: List.generate(userJadwals.length, (index) {
                            final item =
                                userJadwals[index] as Map<String, dynamic>;
                            return Padding(
                              padding: EdgeInsets.only(
                                bottom:
                                    index == userJadwals.length - 1 ? 0 : 12,
                              ),
                              child: _buildScheduleCard(item, colorScheme),
                            );
                          }),
                        ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: () => _bukaForm(),
                    icon: const Icon(Icons.add, color: Colors.white),
                    label: const Text(
                      'Tambahkan Jadwal Baru',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        backgroundColor: colorScheme.surface,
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
                  namaUser: widget.namaUser,
                  userId: widget.userId,
                ),
              ),
            );
          } else if (index == 1) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => MingguanScreen(
                  namaUser: widget.namaUser,
                  userId: widget.userId,
                ),
              ),
            );
          } else if (index == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                  builder: (context) => KalenderScreen(
                        namaUser: widget.namaUser,
                        userId: widget.userId,
                      )),
            );
          } else if (index == 4) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                  builder: (context) => ProfilScreen(
                        namaUser: widget.namaUser,
                        userId: widget.userId,
                      )),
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
