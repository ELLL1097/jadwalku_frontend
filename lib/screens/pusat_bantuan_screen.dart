import 'package:flutter/material.dart';

import '../services/api_service.dart';

enum _HelpStage {
  loading,
  chooseCategory,
  chooseSubOption,
  askResolved,
  describeProblem,
  submitting,
  ended,
}

class _HelpMessage {
  final bool isBot;
  final String text;
  final DateTime time;

  _HelpMessage({
    required this.isBot,
    required this.text,
    DateTime? time,
  }) : time = time ?? DateTime.now();
}

class PusatBantuanScreen extends StatefulWidget {
  final String namaUser;
  final int userId;

  const PusatBantuanScreen({
    super.key,
    required this.namaUser,
    required this.userId,
  });

  @override
  State<PusatBantuanScreen> createState() => _PusatBantuanScreenState();
}

class _PusatBantuanScreenState extends State<PusatBantuanScreen> {
  final List<_HelpMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _problemController = TextEditingController();

  _HelpStage _stage = _HelpStage.loading;
  bool _isTyping = false;

  String _developerEmail = 'iqbalyahya2005@gmail.com';
  String? _userEmail;
  List<Map<String, dynamic>> _categories = [];
  Map<String, dynamic>? _selectedCategory;
  Map<String, dynamic>? _selectedSubOption;

  static final List<Map<String, dynamic>> _fallbackCategories = [
    {
      'id': 'pengingat',
      'title': 'Pengingat & Nada Dering Tidak Bunyi',
      'icon': 'alarm',
      'bot_reply':
          'Baik, mari kita cek masalah pengingat jadwal & nada dering kamu. Pengingat JadwalKu akan berbunyi otomatis sesuai menit sebelum jadwal masuk yang kamu atur. Kendala spesifik mana yang paling sesuai?',
      'sub_options': [
        {
          'id': 'pengingat_chrome',
          'title': 'Saya pakai Chrome, suara tidak keluar',
          'answer':
              'Di browser Chrome, audio bisa diblokir jika tab belum pernah diklik atau dibisukan (mute). Lakukan langkah berikut:\n\n1. Buka menu Profil → Notifikasi → pastikan status Aktif.\n2. Tekan tombol Tes Suara di samping pilihan nada dering untuk memastikan suara keluar di Chrome.\n3. Pastikan tab Chrome tidak dalam keadaan Mute dan volume perangkat aktif.\n4. Izinkan notifikasi browser jika Chrome menampilkan pop-up izin.\n5. Biarkan tab aplikasi JadwalKu tetap terbuka saat menunggu waktu pengingat.',
        },
        {
          'id': 'pengingat_waktu',
          'title': 'Waktu pengingat tidak cocok / telat',
          'answer':
              'Pastikan pengaturan waktu & jadwal sudah sesuai:\n\n1. Cek jam mulai di menu + (Kelola Jadwal), pastikan formatnya HH:MM (contoh 08:00).\n2. Pastikan Hari pada jadwal cocok dengan hari ini (misal: Senin).\n3. Cek Profil → Notifikasi: jika jadwal jam 08:00 dan pengingat diset 10 menit, nada dering pertama berbunyi pukul 07:50.\n4. Periksa jam sistem pada perangkat kamu agar akurat.',
        },
        {
          'id': 'pengingat_ulang',
          'title': 'Pengingat berulang tidak bisa disimpan',
          'answer':
              'Aturan pengingat berulang di JadwalKu:\n\n1. Maksimal jarak pengingat adalah 60 menit sebelum jadwal.\n2. Pengingat hanya aktif maksimal 1 kali per menit.\n3. Jumlah pengulangan (1–5 kali) tidak boleh lebih besar dari jumlah menit sebelum masuk.',
        },
      ],
    },
    {
      'id': 'jadwal_hilang',
      'title': 'Jadwal Tidak Muncul / Salah Hari',
      'icon': 'calendar',
      'bot_reply':
          'Jadwal di aplikasi JadwalKu difilter otomatis berdasarkan akun login dan hari aktif. Masalah mana yang sedang kamu alami?',
      'sub_options': [
        {
          'id': 'jadwal_beranda',
          'title': 'Jadwal tidak tampil di halaman Beranda',
          'answer':
              'Halaman Beranda hanya menampilkan jadwal untuk hari ini saja:\n\n1. Periksa tanggal & hari di bagian atas Beranda.\n2. Buka menu + (Kelola Jadwal) untuk mengecek apakah jadwal sudah dibuat di hari yang sesuai.\n3. Untuk melihat jadwal hari lain, buka tab Mingguan atau Kalender.',
        },
        {
          'id': 'jadwal_server',
          'title': 'Muncul error / gagal memuat data jadwal',
          'answer':
              'Jika jadwal gagal dimuat atau kosong terus:\n\n1. Pastikan server backend Laravel berjalan (php artisan serve).\n2. Pastikan database MySQL (Laragon/XAMPP) dalam keadaan aktif.\n3. Coba pindah tab lalu kembali ke Beranda untuk menyegarkan data.',
        },
        {
          'id': 'jadwal_tanggal_merah',
          'title': 'Jadwal tidak tampil di Kalender pada tanggal tertentu',
          'answer':
              'Di halaman Kalender, ada dua kondisi jadwal tidak ditampilkan:\n\n1. Tanggal yang sudah lewat sebelum hari ini.\n2. Tanggal Merah / Hari Libur Nasional & Cuti Bersama — JadwalKu otomatis meliburkan jadwal pada hari libur tersebut.',
        },
      ],
    },
    {
      'id': 'kelola_jadwal',
      'title': 'Cara Tambah, Edit, atau Hapus Jadwal',
      'icon': 'edit',
      'bot_reply':
          'Semua pengelolaan jadwal ada di menu tanda + pada bilah navigasi bawah. Mana yang ingin kamu ketahui lebih detail?',
      'sub_options': [
        {
          'id': 'cara_tambah',
          'title': 'Cara menambahkan jadwal baru',
          'answer':
              'Langkah menambah jadwal baru:\n\n1. Tekan tombol biru + di tengah navigasi bawah.\n2. Tekan tombol Tambahkan Jadwal Baru.\n3. Isi Nama Pelajaran, pilih Hari, Jam Mulai, Jam Selesai, Ruangan, dan Pengajar.\n4. Tekan Tambah untuk menyimpan.',
        },
        {
          'id': 'cara_edit',
          'title': 'Cara mengubah / edit jadwal yang ada',
          'answer':
              'Langkah mengubah jadwal:\n\n1. Buka menu tanda + (Kelola Jadwal) di navigasi bawah.\n2. Ketuk ikon titik tiga (⋮) pada kolom Tindakan di jadwal yang ingin diubah.\n3. Pilih Edit, ubah data yang diinginkan, lalu tekan Simpan.',
        },
        {
          'id': 'cara_hapus',
          'title': 'Cara menghapus jadwal',
          'answer':
              'Langkah menghapus jadwal:\n\n1. Buka menu tanda + (Kelola Jadwal).\n2. Ketuk ikon titik tiga (⋮) pada jadwal yang ingin dihapus.\n3. Pilih Hapus, lalu tekan Ya pada kotak konfirmasi.',
        },
      ],
    },
    {
      'id': 'akun_profil',
      'title': 'Masalah Akun, Login & Profil',
      'icon': 'person',
      'bot_reply':
          'Baik, mari kita bantu terkait akun dan profil kamu. Kendala mana yang kamu hadapi?',
      'sub_options': [
        {
          'id': 'gagal_login',
          'title': 'Tidak bisa login / gagal masuk',
          'answer':
              'Jika gagal login:\n\n1. Pastikan email dan password yang dimasukkan benar.\n2. Jika belum punya akun, tekan Daftar terlebih dahulu di halaman Login.\n3. Pastikan backend Laravel berjalan di http://127.0.0.1:8000.',
        },
        {
          'id': 'ubah_profil',
          'title': 'Cara ubah nama, jurusan, kelas/semester',
          'answer':
              'Untuk mengubah data profil:\n\n1. Buka tab Profil di kanan bawah.\n2. Pilih menu Ubah Profil & Data Kelas.\n3. Ubah data kamu lalu tekan Simpan.',
        },
        {
          'id': 'tema_gelap',
          'title': 'Pengaturan tema gelap / terang',
          'answer':
              'Buka tab Profil → aktifkan atau matikan sakelar Tampilan Tema Gelap. Pengaturan otomatis tersimpan.',
        },
      ],
    },
    {
      'id': 'bug_lainnya',
      'title': 'Bug / Error Aplikasi Lainnya',
      'icon': 'bug',
      'bot_reply':
          'Kami mohon maaf atas ketidaknyamanannya. Jenis gangguan apa yang kamu temukan di aplikasi?',
      'sub_options': [
        {
          'id': 'tampilan_rusak',
          'title': 'Tampilan aplikasi bermasalah / tidak rapi',
          'answer':
              'Coba langkah cepat berikut:\n\n1. Muat ulang (Refresh) browser atau restart aplikasi.\n2. Coba ubah mode tema Gelap/Terang di Profil lalu kembalikan lagi.\n3. Jika masih bermasalah, pilih Tidak di bawah agar langsung dilaporkan ke pengembang.',
        },
        {
          'id': 'fitur_error',
          'title': 'Tombol tidak merespons / error tak terduga',
          'answer':
              'Coba langkah berikut terlebih dahulu:\n\n1. Pastikan koneksi ke server Laravel (127.0.0.1:8000) aktif.\n2. Logout lalu login kembali untuk menyegarkan sesi akun.\n3. Jika error tetap muncul, pilih Tidak di pertanyaan berikutnya dan jelaskan kronologinya.',
        },
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    _initHelpCenter();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _problemController.dispose();
    super.dispose();
  }

  Future<void> _initHelpCenter() async {
    setState(() {
      _messages.clear();
      _selectedCategory = null;
      _selectedSubOption = null;
      _problemController.clear();
      _stage = _HelpStage.loading;
      _isTyping = true;
    });

    final session = await ApiService.loadSessionCookie();
    _userEmail = session?['email']?.toString();

    final remoteData = await ApiService.getHelpCenterFlows();
    String greeting =
        'Halo ${widget.namaUser}! Selamat datang di Pusat Bantuan JadwalKu.\n\nSilakan pilih kategori keluhan yang sedang kamu alami di bawah ini:';

    if (remoteData != null) {
      if (remoteData['developer_email'] is String) {
        _developerEmail = remoteData['developer_email'] as String;
      }
      if (remoteData['categories'] is List &&
          (remoteData['categories'] as List).isNotEmpty) {
        _categories = (remoteData['categories'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } else {
        _categories = _fallbackCategories;
      }
    } else {
      _categories = _fallbackCategories;
    }

    if (!mounted) return;
    setState(() {
      _isTyping = false;
      _messages.add(_HelpMessage(isBot: true, text: greeting));
      _stage = _HelpStage.chooseCategory;
    });
    _scrollToBottom();
  }

  Future<void> _addBotReplyWithDelay(
    String text, {
    required _HelpStage nextStage,
  }) async {
    setState(() => _isTyping = true);
    _scrollToBottom();
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;
    setState(() {
      _isTyping = false;
      _messages.add(_HelpMessage(isBot: true, text: text));
      _stage = nextStage;
    });
    _scrollToBottom();
  }

  Future<void> _onSelectCategory(Map<String, dynamic> category) async {
    final title = (category['title'] ?? '').toString();
    final botReply = (category['bot_reply'] ??
            'Silakan pilih detail masalah yang paling sesuai:')
        .toString();

    setState(() {
      _selectedCategory = category;
      _selectedSubOption = null;
      _messages.add(_HelpMessage(isBot: false, text: title));
    });
    _scrollToBottom();

    await _addBotReplyWithDelay(
      botReply,
      nextStage: _HelpStage.chooseSubOption,
    );
  }

  Future<void> _onSelectSubOption(Map<String, dynamic> subOption) async {
    final title = (subOption['title'] ?? '').toString();
    final answer = (subOption['answer'] ?? '').toString();

    setState(() {
      _selectedSubOption = subOption;
      _messages.add(_HelpMessage(isBot: false, text: title));
    });
    _scrollToBottom();

    setState(() => _isTyping = true);
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;

    setState(() {
      _messages.add(_HelpMessage(isBot: true, text: answer));
    });
    _scrollToBottom();

    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted) return;

    setState(() {
      _isTyping = false;
      _messages.add(
        _HelpMessage(
          isBot: true,
          text: 'Apakah masalah ini teratasi?',
        ),
      );
      _stage = _HelpStage.askResolved;
    });
    _scrollToBottom();
  }

  Future<void> _onAnswerResolved(bool resolved) async {
    if (resolved) {
      setState(() {
        _messages.add(_HelpMessage(isBot: false, text: 'Ya, masalah teratasi'));
      });
      await _addBotReplyWithDelay(
        'Alhamdulillah, senang bisa membantu ${widget.namaUser}! 🎉\n\nSesi chat Pusat Bantuan ini telah selesai. Jika suatu saat kamu mengalami kendala lain, kamu bisa kembali ke sini kapan saja.',
        nextStage: _HelpStage.ended,
      );
    } else {
      setState(() {
        _messages
            .add(_HelpMessage(isBot: false, text: 'Tidak, belum teratasi'));
      });
      await _addBotReplyWithDelay(
        'Mohon maaf kendala kamu belum teratasi. 😔\n\nSilakan jelaskan masalah kamu secara detail pada kolom di bawah ini. Laporanmu akan langsung kami teruskan ke email pengembang ($_developerEmail) untuk segera ditindaklanjuti.',
        nextStage: _HelpStage.describeProblem,
      );
    }
  }

  Future<void> _submitUserProblem() async {
    final deskripsi = _problemController.text.trim();
    if (deskripsi.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Silakan tulis penjelasan masalah kamu terlebih dahulu.'),
        ),
      );
      return;
    }

    _problemController.clear();
    setState(() {
      _messages.add(_HelpMessage(isBot: false, text: deskripsi));
      _stage = _HelpStage.submitting;
      _isTyping = true;
    });
    _scrollToBottom();

    final riwayatChat = _messages
        .map((m) => {
              'pengirim': m.isBot ? 'CS AI' : widget.namaUser,
              'pesan': m.text,
            })
        .toList();

    final result = await ApiService.submitHelpCenterTicket(
      userId: widget.userId,
      namaUser: widget.namaUser,
      emailUser: _userEmail,
      kategori: (_selectedCategory?['title'] ?? 'Keluhan Umum').toString(),
      subKategori: (_selectedSubOption?['title'] ?? '-').toString(),
      riwayatChat: riwayatChat,
      deskripsiMasalah: deskripsi,
    );

    if (!mounted) return;

    if (result != null && result['success'] == true) {
      final data = result['data'] as Map<String, dynamic>?;
      final ticketCode = data?['ticket_code']?.toString() ?? 'JK-TERKIRIM';
      final devEmail = data?['developer_email']?.toString() ?? _developerEmail;

      setState(() {
        _isTyping = false;
        _messages.add(
          _HelpMessage(
            isBot: true,
            text:
                'Terima kasih ${widget.namaUser}! Laporan kamu sudah berhasil diterima dan diteruskan ke email pengembang ($devEmail).\n\n📋 Kode Tiket: $ticketCode\n\nTim kami akan segera meninjau kendala kamu. Sesi chat ini telah berakhir.',
          ),
        );
        _stage = _HelpStage.ended;
      });
    } else {
      final errorMessage = result?['message']?.toString();
      setState(() {
        _isTyping = false;
        _messages.add(
          _HelpMessage(
            isBot: true,
            text: errorMessage?.isNotEmpty == true
                ? errorMessage!
                : 'Maaf, gagal menghubungi server backend Laravel untuk mengirim laporan. Pastikan server aktif, lalu coba kirim ulang penjelasanmu ya.',
          ),
        );
        _stage = _HelpStage.describeProblem;
        _problemController.text = deskripsi;
      });
    }
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  IconData _iconForName(String? name) {
    switch (name) {
      case 'alarm':
        return Icons.notifications_active_outlined;
      case 'calendar':
        return Icons.calendar_month_outlined;
      case 'edit':
        return Icons.edit_calendar_outlined;
      case 'person':
        return Icons.person_outline;
      case 'bug':
        return Icons.bug_report_outlined;
      default:
        return Icons.help_outline;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
    final surfaceColor = isDark ? const Color(0xFF1E293B) : Colors.white;
    final textPrimary = isDark ? Colors.white : const Color(0xFF0F172A);
    final textSecondary = isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: surfaceColor,
        elevation: 0.5,
        iconTheme: IconThemeData(color: textPrimary),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF0EA5E9)],
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.support_agent_rounded,
                color: Colors.white,
                size: 22,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pusat Bantuan',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: Colors.green,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      'CS AI JadwalKu • Online',
                      style: TextStyle(fontSize: 11.5, color: textSecondary),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Mulai ulang chat',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _initHelpCenter,
          ),
        ],
      ),
      body: Column(
        children: [
          // Area Percakapan
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              itemCount: _messages.length + (_isTyping ? 1 : 0),
              itemBuilder: (context, index) {
                if (_isTyping && index == _messages.length) {
                  return _buildTypingBubble(surfaceColor, textSecondary);
                }
                final msg = _messages[index];
                return _buildChatBubble(
                  msg,
                  isDark: isDark,
                  surfaceColor: surfaceColor,
                  textPrimary: textPrimary,
                );
              },
            ),
          ),

          // Area Pilihan Interaktif / Input Masalah
          _buildBottomActionPanel(
            isDark: isDark,
            surfaceColor: surfaceColor,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
          ),
        ],
      ),
    );
  }

  Widget _buildChatBubble(
    _HelpMessage msg, {
    required bool isDark,
    required Color surfaceColor,
    required Color textPrimary,
  }) {
    final isBot = msg.isBot;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isBot ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isBot) ...[
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.blue.shade600,
              child: const Icon(
                Icons.support_agent_rounded,
                size: 18,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: isBot ? surfaceColor : Colors.blue.shade600,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(isBot ? 4 : 18),
                  bottomRight: Radius.circular(isBot ? 18 : 4),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                msg.text,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: isBot ? textPrimary : Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingBubble(Color surfaceColor, Color textSecondary) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.blue.shade600,
            child: const Icon(
              Icons.support_agent_rounded,
              size: 18,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'CS AI sedang mengetik...',
              style: TextStyle(
                fontSize: 12.5,
                fontStyle: FontStyle.italic,
                color: textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomActionPanel({
    required bool isDark,
    required Color surfaceColor,
    required Color textPrimary,
    required Color textSecondary,
  }) {
    if (_isTyping ||
        _stage == _HelpStage.loading ||
        _stage == _HelpStage.submitting) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        color: surfaceColor,
        child: const Center(
          child: SizedBox(
            height: 20,
            width: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    if (_stage == _HelpStage.chooseCategory) {
      return Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxHeight: 290),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pilih Kategori Keluhan:',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: textSecondary,
                ),
              ),
              const SizedBox(height: 10),
              ..._categories.map((cat) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => _onSelectCategory(cat),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF0F172A)
                            : Colors.blue.shade50.withValues(alpha: 0.65),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.blue.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            _iconForName(cat['icon']?.toString()),
                            size: 20,
                            color: Colors.blue.shade600,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              (cat['title'] ?? '').toString(),
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: textPrimary,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: textSecondary,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      );
    }

    if (_stage == _HelpStage.chooseSubOption) {
      final subOptions =
          (_selectedCategory?['sub_options'] as List? ?? const [])
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();

      return Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxHeight: 280),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Pilih Kendala Spesifik:',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: textSecondary,
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _stage = _HelpStage.chooseCategory);
                    },
                    child: const Text('Ganti Kategori'),
                  ),
                ],
              ),
              ...subOptions.map((opt) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => _onSelectSubOption(opt),
                      style: OutlinedButton.styleFrom(
                        alignment: Alignment.centerLeft,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        side: BorderSide(
                          color: Colors.blue.withValues(alpha: 0.4),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        (opt['title'] ?? '').toString(),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: textPrimary,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      );
    }

    if (_stage == _HelpStage.askResolved) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Apakah masalah ini teratasi?',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _onAnswerResolved(true),
                    icon: const Icon(Icons.check_circle_outline,
                        color: Colors.white),
                    label: const Text(
                      'Ya, Teratasi',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade600,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _onAnswerResolved(false),
                    icon:
                        const Icon(Icons.cancel_outlined, color: Colors.white),
                    label: const Text(
                      'Tidak',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red.shade600,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    if (_stage == _HelpStage.describeProblem) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          16,
          12,
          16,
          MediaQuery.of(context).viewInsets.bottom + 14,
        ),
        decoration: BoxDecoration(
          color: surfaceColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.08),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Kirim laporan langsung ke $_developerEmail',
              style: TextStyle(fontSize: 11.5, color: textSecondary),
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: _problemController,
                    maxLines: 3,
                    minLines: 1,
                    style: TextStyle(color: textPrimary, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Jelaskan masalah kamu secara detail...',
                      hintStyle: TextStyle(color: textSecondary),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF0F172A)
                          : const Color(0xFFF1F5F9),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: BoxDecoration(
                    color: Colors.blue.shade600,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: IconButton(
                    onPressed: _submitUserProblem,
                    icon: const Icon(Icons.send_rounded, color: Colors.white),
                    tooltip: 'Kirim Laporan',
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // _HelpStage.ended
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _initHelpCenter,
              icon: const Icon(Icons.chat_bubble_outline_rounded),
              label: const Text('Mulai Chat Baru'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              label: const Text(
                'Selesai',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue.shade600,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
