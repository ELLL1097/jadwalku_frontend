import 'package:flutter/material.dart';
import '../services/api_service.dart';
import 'beranda_screen.dart';
import 'mingguan_screen.dart';
import 'tambah_jadwal_screen.dart';
import 'profile_screen.dart';

class KalenderScreen extends StatefulWidget {
  final String namaUser;
  final int userId;

  const KalenderScreen({
    super.key,
    this.namaUser = 'ELLL',
    this.userId = 1,
  });

  @override
  State<KalenderScreen> createState() => _KalenderScreenState();
}

class _KalenderScreenState extends State<KalenderScreen> {
  final int _currentIndex = 3;
  late DateTime _selectedDate;
  late DateTime _focusedMonth;
  late Future<List<dynamic>> _futureJadwals;

  static const List<String> _monthNames = [
    '',
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const Map<int, String> _weekdayToHari = {
    1: 'Senin',
    2: 'Selasa',
    3: 'Rabu',
    4: 'Kamis',
    5: 'Jumat',
    6: 'Sabtu',
    7: 'Minggu',
  };

  // Hari Libur Nasional & Cuti Bersama Indonesia 2026 (format "YYYY-MM-DD")
  final Map<String, String> _tanggalMerah = {
    '2026-01-01': 'Tahun Baru 2026 Masehi',
    '2026-01-16': "Isra' Mi'raj Nabi Muhammad SAW",
    '2026-02-16': 'Cuti Bersama Tahun Baru Imlek 2577 Kongzili',
    '2026-02-17': 'Tahun Baru Imlek 2577 Kongzili',
    '2026-03-18': 'Cuti Bersama Hari Suci Nyepi',
    '2026-03-19': 'Hari Suci Nyepi Tahun Baru Saka 1948',
    '2026-03-20': 'Cuti Bersama Idul Fitri 1447 H',
    '2026-03-21': 'Hari Raya Idul Fitri 1447 H',
    '2026-03-22': 'Hari Raya Idul Fitri 1447 H',
    '2026-03-23': 'Cuti Bersama Idul Fitri 1447 H',
    '2026-03-24': 'Cuti Bersama Idul Fitri 1447 H',
    '2026-04-03': 'Wafat Yesus Kristus',
    '2026-04-05': 'Kebangkitan Yesus Kristus (Paskah)',
    '2026-05-01': 'Hari Buruh Internasional',
    '2026-05-14': 'Kenaikan Yesus Kristus',
    '2026-05-15': 'Cuti Bersama Kenaikan Yesus Kristus',
    '2026-05-27': 'Hari Raya Idul Adha 1447 H',
    '2026-05-28': 'Cuti Bersama Idul Adha 1447 H',
    '2026-05-31': 'Hari Raya Waisak 2570 BE',
    '2026-06-01': 'Hari Lahir Pancasila',
    '2026-06-16': 'Tahun Baru Islam 1448 H',
    '2026-08-17': 'Hari Kemerdekaan Republik Indonesia',
    '2026-08-25': 'Maulid Nabi Muhammad SAW',
    '2026-12-24': 'Cuti Bersama Kelahiran Yesus Kristus',
    '2026-12-25': 'Hari Raya Natal',
    '2027-01-01': 'Tahun Baru 2027 Masehi',
    '2027-01-05': "Isra' Mi'raj Nabi Muhammad SAW",
    '2027-02-05': 'Cuti Bersama Tahun Baru Imlek, 2578 Kongzili',
    '2027-02-06': 'Tahun Baru Imlek, 2578 Kongzili',
    '2027-03-07': 'Cuti Bersama Hari Suci Nyepi',
    '2027-03-08': 'Hari Suci Nyepi Tahun Baru Saka 1949',
    '2027-03-09': 'Cuti Bersama Idul Fitri 1448 H',
    '2027-03-10': 'Hari Raya Idul Fitri 1448 H',
    '2027-03-11': 'Hari Raya Idul Fitri 1448 H',
    '2027-03-12': 'Cuti Bersama Idul Fitri 1448 H',
    '2027-03-13': 'Cuti Bersama Idul Fitri 1448 H',
    '2027-03-15': 'Cuti Bersama Idul Fitri 1448 H',
    '2027-03-26': 'Wafat Isa Almasih',
    '2027-03-28': 'Hari Paskah',
    '2027-05-01': 'Hari Buruh Internasional',
    '2027-05-06': 'Kenaikan Isa Almasih',
    '2027-05-18': 'Cuti Bersama Idul Adha 1448 H',
    '2027-05-19': 'Cuti Bersama Idul Adha 1448 H',
    '2027-05-20': 'Hari Raya Idul Adha 1448 H',
    '2027-05-21': 'Cuti Bersama Idul Adha 1448 H',
    '2027-06-01': 'Hari Lahir Pancasila',
    '2027-06-05': 'Tahun Baru Hijriah 1449 H',
    '2027-08-15': 'Maulid Nabi Muhammad SAW',
    '2027-08-17': 'Hari Kemerdekaan Republik Indonesia',
    '2027-12-24': 'Cuti Bersama Natal',
    '2027-12-25': 'Hari Raya Natal',
  };

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _focusedMonth = DateTime(now.year, now.month, 1);
    _futureJadwals = ApiService.getJadwals();
  }

  String _formatDateKey(DateTime date) {
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '${date.year}-$m-$d';
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  List<String> _getMakulUntukTanggal(
    List<dynamic> allJadwals,
    DateTime targetDate,
  ) {
    final today = _dateOnly(DateTime.now());
    final dayOnly = _dateOnly(targetDate);

    // Tanggal yang sudah lewat tampil putih biasa tanpa jadwal
    if (dayOnly.isBefore(today)) {
      return [];
    }

    // Tanggal merah / cuti bersama tidak menampilkan jadwal kuliah
    if (_tanggalMerah.containsKey(_formatDateKey(dayOnly))) {
      return [];
    }

    final String namaHari = _weekdayToHari[dayOnly.weekday] ?? '';

    final List<String> hasil = [];
    for (final raw in allJadwals) {
      if (raw is! Map<String, dynamic>) continue;
      final bool samaUser =
          raw['user_id'].toString() == widget.userId.toString();
      final String hariItem =
          (raw['hari'] ?? '').toString().trim().toLowerCase();
      final bool samaHari = hariItem == namaHari.toLowerCase() ||
          (namaHari == 'Jumat' && hariItem == "jum'at");

      if (samaUser && samaHari) {
        final String mapel = (raw['nama_mapel'] ?? '').toString().trim();
        if (mapel.isNotEmpty) {
          hasil.add(mapel);
        }
      }
    }
    return hasil;
  }

  void _gantiBulan(int delta) {
    setState(() {
      _focusedMonth =
          DateTime(_focusedMonth.year, _focusedMonth.month + delta, 1);
      final maxDay =
          DateUtils.getDaysInMonth(_focusedMonth.year, _focusedMonth.month);
      final clampedDay = _selectedDate.day.clamp(1, maxDay);
      _selectedDate =
          DateTime(_focusedMonth.year, _focusedMonth.month, clampedDay);
    });
  }

  @override
  Widget build(BuildContext context) {
    final int daysInMonth =
        DateUtils.getDaysInMonth(_focusedMonth.year, _focusedMonth.month);
    final int firstWeekday =
        DateTime(_focusedMonth.year, _focusedMonth.month, 1).weekday;
    final String judulBulan =
        '${_monthNames[_focusedMonth.month]} ${_focusedMonth.year}';
    final String judulTanggalDipilih =
        '${_selectedDate.day} ${_monthNames[_selectedDate.month]} ${_selectedDate.year}';

    final String selectedKey = _formatDateKey(_selectedDate);
    final bool isHariLibur = _tanggalMerah.containsKey(selectedKey);
    final String? namaLibur = _tanggalMerah[selectedKey];
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'Kalender Akademik (${widget.namaUser})',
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
          final List<dynamic> allJadwals = snapshot.data ?? [];
          final List<String> makulDipilih =
              _getMakulUntukTanggal(allJadwals, _selectedDate);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Card Kalender Full
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Header Bulan & Navigasi
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            judulBulan,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(
                                icon: const Icon(Icons.chevron_left),
                                onPressed: () => _gantiBulan(-1),
                              ),
                              IconButton(
                                icon: const Icon(Icons.chevron_right),
                                onPressed: () => _gantiBulan(1),
                              ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Header Nama Hari (Sen - Min)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildDayHeader('Sen', isRed: false),
                          _buildDayHeader('Sel', isRed: false),
                          _buildDayHeader('Rab', isRed: false),
                          _buildDayHeader('Kam', isRed: false),
                          _buildDayHeader('Jum', isRed: false),
                          _buildDayHeader('Sab', isRed: false),
                          _buildDayHeader('Min', isRed: true),
                        ],
                      ),
                      const Divider(height: 24),

                      // Grid Tanggal
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: daysInMonth + (firstWeekday - 1),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 7,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                        ),
                        itemBuilder: (context, index) {
                          if (index < firstWeekday - 1) {
                            return const SizedBox.shrink();
                          }

                          final int dayNumber = index - (firstWeekday - 1) + 1;
                          final DateTime cellDate = DateTime(
                            _focusedMonth.year,
                            _focusedMonth.month,
                            dayNumber,
                          );
                          final String cellKey = _formatDateKey(cellDate);

                          final bool isSelected =
                              _selectedDate.year == cellDate.year &&
                                  _selectedDate.month == cellDate.month &&
                                  _selectedDate.day == cellDate.day;

                          final List<String> makulCell =
                              _getMakulUntukTanggal(allJadwals, cellDate);
                          final bool hasClass = makulCell.isNotEmpty;
                          final bool isRedDate = (index % 7 == 6) ||
                              _tanggalMerah.containsKey(cellKey);

                          return GestureDetector(
                            onTap: () {
                              setState(() {
                                _selectedDate = cellDate;
                              });
                            },
                            child: Container(
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? colorScheme.primary
                                    : (hasClass
                                        ? colorScheme.primaryContainer
                                        : colorScheme.surface),
                                borderRadius: BorderRadius.circular(12),
                                border: isSelected
                                    ? null
                                    : (hasClass
                                        ? Border.all(
                                            color:
                                                colorScheme.primary.withValues(
                                            alpha: 0.35,
                                          ))
                                        : null),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    '$dayNumber',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: isSelected
                                          ? Colors.white
                                          : (isRedDate
                                              ? Colors.red
                                              : colorScheme.onSurface),
                                    ),
                                  ),
                                  if (hasClass && !isSelected)
                                    Container(
                                      margin: const EdgeInsets.only(top: 4),
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: colorScheme.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Section Ringkasan Tanggal Terpilih
                Text(
                  'Jadwal Tanggal $judulTanggalDipilih',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),

                // Warning jika Tanggal Merah / Libur
                if (isHariLibur) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: colorScheme.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.event_available,
                          color: colorScheme.onErrorContainer,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Tanggal Merah: $namaLibur',
                            style: TextStyle(
                              color: colorScheme.onErrorContainer,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Daftar Nama Mapel / Makul di Tanggal Terpilih
                if (snapshot.connectionState == ConnectionState.waiting) ...[
                  const Center(child: CircularProgressIndicator()),
                ] else if (makulDipilih.isEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Center(
                      child: Text(
                        isHariLibur
                            ? 'Libur / tidak ada jadwal kuliah'
                            : 'Tidak ada jadwal kuliah / pelajaran',
                        style: TextStyle(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: makulDipilih.length,
                    itemBuilder: (context, index) {
                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.02),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: colorScheme.primaryContainer,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.menu_book,
                                size: 18,
                                color: colorScheme.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                makulDipilih[index],
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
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
          } else if (index == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => TambahJadwalScreen(
                  namaUser: widget.namaUser,
                  userId: widget.userId,
                ),
              ),
            ).then((_) {
              if (mounted) {
                setState(() {
                  _futureJadwals = ApiService.getJadwals();
                });
              }
            });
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

  Widget _buildDayHeader(String label, {required bool isRed}) {
    return SizedBox(
      width: 32,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 13,
          color: isRed ? Colors.red : const Color(0xFF64748B),
        ),
      ),
    );
  }
}
