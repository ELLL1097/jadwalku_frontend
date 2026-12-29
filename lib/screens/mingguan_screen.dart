import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'beranda_screen.dart';
import 'kalender_screen.dart';
import 'profile_screen.dart';
import 'tambah_jadwal_screen.dart';

class MingguanScreen extends StatefulWidget {
  final String namaUser;
  final int userId;

  const MingguanScreen({
    super.key,
    this.namaUser = 'ELLL',
    this.userId = 1,
  });

  @override
  State<MingguanScreen> createState() => _MingguanScreenState();
}

class _MingguanScreenState extends State<MingguanScreen> {
  int selectedDayIndex = 0;
  final int _currentIndex = 1; // Tab aktif di Mingguan

  static const List<String> hariList = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  @override
  void initState() {
    super.initState();
    // Otomatis pilih hari ini (1 = Senin .. 7 = Minggu)
    final todayIndex = (DateTime.now().weekday - 1).clamp(0, hariList.length - 1);
    selectedDayIndex = todayIndex;
  }

  Widget _buildDayChip(int index, ColorScheme colorScheme, {bool expanded = false}) {
    final bool isSelected = selectedDayIndex == index;
    final chip = GestureDetector(
      onTap: () {
        setState(() {
          selectedDayIndex = index;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: EdgeInsets.only(right: expanded ? 6 : 8),
        padding: EdgeInsets.symmetric(
          horizontal: expanded ? 6 : 16,
          vertical: 10,
        ),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected
              ? colorScheme.primary
              : colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(25),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: colorScheme.primary.withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ]
              : null,
        ),
        child: Text(
          hariList[index],
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 13,
            color: isSelected ? Colors.white : colorScheme.onSurfaceVariant,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
          ),
        ),
      ),
    );

    return expanded ? Expanded(child: chip) : chip;
  }

  @override
  Widget build(BuildContext context) {
    String hariAktif = hariList[selectedDayIndex];
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Rekap Jadwal Mingguan',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: colorScheme.onSurface,
          ),
        ),
        backgroundColor: colorScheme.surface,
        elevation: 0,
        centerTitle: false,
      ),
      body: Column(
        children: [
          // Selector Hari Full 7 Hari (Senin - Minggu), responsif di layar kecil & web
          Container(
            color: colorScheme.surface,
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final bool useFullWidthRow = constraints.maxWidth >= 620;
                if (useFullWidthRow) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: List.generate(
                        hariList.length,
                        (index) => _buildDayChip(
                          index,
                          colorScheme,
                          expanded: true,
                        ),
                      ),
                    ),
                  );
                }
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: List.generate(
                      hariList.length,
                      (index) => _buildDayChip(index, colorScheme),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),

          // Content List Jadwal dari Database Laravel
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: ApiService.getJadwals(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('Gagal memuat jadwal: ${snapshot.error}'),
                  );
                }

                List<dynamic> allJadwals = snapshot.data ?? [];

                // Filter jadwal sesuai user_id yang login dan hari yang dipilih
                List<dynamic> listJadwal = allJadwals.where((item) {
                  bool matchUser =
                      item['user_id'].toString() == widget.userId.toString();
                  final rawHari =
                      (item['hari'] ?? '').toString().trim().toLowerCase();
                  final targetHari = hariAktif.toLowerCase();
                  bool matchDay = rawHari == targetHari ||
                      (targetHari == 'jumat' && rawHari == "jum'at");
                  return matchUser && matchDay;
                }).toList();

                if (listJadwal.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.event_busy,
                            size: 64, color: Colors.grey),
                        const SizedBox(height: 12),
                        Text(
                          'Tidak ada kelas di hari $hariAktif 🎉',
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant,
                            fontSize: 15,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: listJadwal.length,
                  itemBuilder: (context, index) {
                    final item = listJadwal[index];
                    final String mapel = (item['nama_mapel'] ?? '').toString();
                    final String pengajar =
                        (item['pengajar'] ?? 'Belum diatur').toString();
                    final String ruangan = (item['ruangan'] ?? '-').toString();
                    final String jamMulai =
                        (item['jam_mulai'] ?? '').toString();
                    final String jamSelesai =
                        (item['jam_selesai'] ?? '').toString();

                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          // Garis Akses Warna
                          Container(
                            width: 4,
                            height: 50,
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                          const SizedBox(width: 14),

                          // Detail Makul & Pengajar
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mapel,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.person_outline,
                                      size: 14,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        pengajar,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          // Jam & Ruangan
                          const SizedBox(width: 8),
                          Flexible(
                            flex: 0,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 130),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: colorScheme.primaryContainer,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      '$jamMulai - $jamSelesai',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.onPrimaryContainer,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    ruangan,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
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
          } else if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TambahJadwalScreen(
                  namaUser: widget.namaUser,
                  userId: widget.userId,
                ),
              ),
            ).then((_) => setState(() {}));
          } else if (index == 3) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => KalenderScreen(
                  namaUser: widget.namaUser,
                  userId: widget.userId,
                ),
              ),
            );
          } else if (index == 4) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => ProfilScreen(
                  namaUser: widget.namaUser,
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
