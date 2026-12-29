import 'package:flutter/material.dart';

import '../services/api_service.dart';

class _ChatMessage {
  final bool isBot;
  final String text;
  final List<String> suggestions;

  _ChatMessage({
    required this.isBot,
    required this.text,
    this.suggestions = const [],
  });
}

class ChatbotScreen extends StatefulWidget {
  final String namaUser;
  final int userId;

  const ChatbotScreen({
    super.key,
    required this.namaUser,
    required this.userId,
  });

  @override
  State<ChatbotScreen> createState() => _ChatbotScreenState();
}

class _ChatbotScreenState extends State<ChatbotScreen> {
  final List<_ChatMessage> _messages = [];
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isThinking = false;

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _sendMessage([String? customText]) async {
    final text = (customText ?? _inputController.text).trim();
    if (text.isEmpty || _isThinking) return;

    if (customText == null) {
      _inputController.clear();
    }

    setState(() {
      _messages.add(_ChatMessage(isBot: false, text: text));
      _isThinking = true;
    });
    _scrollToBottom();

    final remote = await ApiService.askChatbot(
      userId: widget.userId,
      message: text,
    );

    if (!mounted) return;

    if (remote != null && remote['reply'] is String) {
      final rawSuggestions = remote['suggestions'];
      final suggestions = rawSuggestions is List
          ? rawSuggestions.map((e) => e.toString()).toList()
          : <String>[];
      setState(() {
        _isThinking = false;
        _messages.add(
          _ChatMessage(
            isBot: true,
            text: remote['reply'] as String,
            suggestions: suggestions,
          ),
        );
      });
    } else {
      // Fallback pintar lokal jika backend sedang tidak aktif
      final local = _localFallbackReply(text);
      setState(() {
        _isThinking = false;
        _messages.add(local);
      });
    }
    _scrollToBottom();
  }

  _ChatMessage _localFallbackReply(String rawMessage) {
    final msg = rawMessage.toLowerCase();

    bool hasAny(List<String> keys) => keys.any((k) => msg.contains(k));

    if (hasAny(['ubah', 'ngubah', 'edit', 'ganti', 'rubah']) &&
        hasAny(['jadwal', 'mapel', 'matkul', 'pelajaran', 'jam'])) {
      return _ChatMessage(
        isBot: true,
        text:
            'Untuk mengubah jadwal, buka menu tanda **+** (Kelola Jadwal) di navigasi bawah, lalu pilih ikon **titik tiga (⋮)** pada jadwal yang ingin diubah, pilih **Edit**, ubah apa saja yang mau diubah, lalu tekan **Simpan**.',
        suggestions: const ['Cara hapus jadwal', 'Cara tambah jadwal'],
      );
    }

    if (hasAny(['tambah', 'nambah', 'buat', 'bikin', 'masukin']) &&
        hasAny(['jadwal', 'mapel', 'matkul', 'pelajaran'])) {
      return _ChatMessage(
        isBot: true,
        text:
            'Ketuk tombol tanda **+** di tengah navigasi bawah, lalu tekan **Tambahkan Jadwal Baru**. Isi Nama Pelajaran, Hari, Jam Mulai, Jam Selesai, Ruangan, dan Pengajar, lalu tekan **Tambah**.',
        suggestions: const ['Cara ubah jadwal', 'Cara atur pengingat'],
      );
    }

    if (hasAny(['hapus', 'buang', 'ilangin', 'delete']) &&
        hasAny(['jadwal', 'mapel', 'matkul', 'pelajaran'])) {
      return _ChatMessage(
        isBot: true,
        text:
            'Buka menu tanda **+** (Kelola Jadwal), ketuk ikon **titik tiga (⋮)** pada jadwal yang ingin dihapus, pilih **Hapus**, lalu tekan **Ya** untuk konfirmasi.',
        suggestions: const ['Cara tambah jadwal', 'Cara ubah jadwal'],
      );
    }

    if (hasAny([
      'pengingat',
      'notifikasi',
      'notif',
      'alarm',
      'dering',
      'ringtone',
      'suara',
      'bunyi',
    ])) {
      return _ChatMessage(
        isBot: true,
        text:
            'Buka menu **Profil** di kanan bawah → pilih **Notifikasi**. Aktifkan pengingat, atur berapa menit sebelum jadwal masuk (1–60 menit), jumlah pengulangan (1–5x), dan pilih **Nada Dering** (bisa langsung dites dengan tombol **Tes**), lalu tekan **Simpan Pengaturan**.',
        suggestions: const ['Cara ubah jadwal', 'Cara aktifkan tema gelap'],
      );
    }

    if (hasAny(['tema', 'gelap', 'dark', 'terang'])) {
      return _ChatMessage(
        isBot: true,
        text:
            'Buka menu **Profil** di kanan bawah → aktifkan atau matikan tombol **Tampilan Tema Gelap**.',
        suggestions: const ['Cara ubah profil', 'Cara atur pengingat'],
      );
    }

    if (hasAny(['profil', 'jurusan', 'semester', 'kelas'])) {
      return _ChatMessage(
        isBot: true,
        text:
            'Buka menu **Profil** → pilih **Ubah Profil & Data Kelas**, ubah data kamu, lalu tekan **Simpan**.',
        suggestions: const ['Cara aktifkan tema gelap'],
      );
    }

    if (hasAny(['kalender', 'libur', 'tanggal merah'])) {
      return _ChatMessage(
        isBot: true,
        text:
            'Buka tab **Kalender** di navigasi bawah. Tanggal dengan titik biru menandakan ada jadwal, sedangkan tanggal merah menandakan hari libur nasional/cuti bersama.',
        suggestions: const ['Cara lihat jadwal mingguan'],
      );
    }

    if (hasAny(['bantuan', 'lapor', 'cs', 'bug', 'error'])) {
      return _ChatMessage(
        isBot: true,
        text:
            'Untuk melaporkan kendala, buka **Profil → Pusat Bantuan**. Pilih kategori keluhanmu, dan jika belum teratasi kamu bisa mengirim laporan langsung ke email pengembang.',
      );
    }

    if (hasAny(['belajar', 'hafal', 'ujian', 'uts', 'uas', 'paham'])) {
      return _ChatMessage(
        isBot: true,
        text:
            'Tips belajar efektif biar cepat paham:\n\n1. **Active Recall** — tutup catatan lalu coba jelaskan ulang dengan kata-katamu sendiri.\n2. **Pomodoro** — fokus 25 menit, istirahat 5 menit.\n3. **Cicil materi** sedikit demi sedikit setiap hari dan pastikan tidur cukup!',
        suggestions: const ['Tips manajemen waktu', 'Jadwal hari ini apa?'],
      );
    }

    if (hasAny(['manajemen waktu', 'atur waktu', 'produktif', 'deadline', 'mager', 'malas', 'fokus'])) {
      return _ChatMessage(
        isBot: true,
        text:
            'Untuk mengatur waktu & melawan mager:\n\n1. Tentukan **3 prioritas utama** setiap hari.\n2. Mulai dengan aturan **5 menit aja** biar otak nggak berat duluan.\n3. Manfaatkan menu **Mingguan (Senin–Minggu)** di JadwalKu untuk memantau waktu kosongmu!',
        suggestions: const ['Tips belajar efektif', 'Cara atur pengingat'],
      );
    }

    return _ChatMessage(
      isBot: true,
      text:
          'Halo ${widget.namaUser}! Aku JadwalKu AI. Kamu bisa tanyakan cara pakai fitur JadwalKu, cek jadwalmu, atau minta tips belajar, manajemen waktu, dan produktivitas harian!',
      suggestions: const [
        'Gimana cara ngubah jadwal?',
        'Tips belajar efektif',
        'Tips manajemen waktu',
      ],
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// Render teks dengan format sederhana **tebal** agar tampilan chat rapi.
  Widget _buildFormattedText(String text, Color textColor) {
    final spans = <TextSpan>[];
    final regex = RegExp(r'\*\*(.+?)\*\*');
    int lastIndex = 0;

    for (final match in regex.allMatches(text)) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(text: text.substring(lastIndex, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      );
      lastIndex = match.end;
    }

    if (lastIndex < text.length) {
      spans.add(TextSpan(text: text.substring(lastIndex)));
    }

    return RichText(
      text: TextSpan(
        style: TextStyle(
          fontSize: 14,
          height: 1.48,
          color: textColor,
        ),
        children: spans,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC);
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
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF38BDF8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.alarm_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'JadwalKu AI',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: textPrimary,
                  ),
                ),
                Text(
                  'Asisten Tanya-Jawab Aplikasi',
                  style: TextStyle(fontSize: 11.5, color: textSecondary),
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (_messages.isNotEmpty)
            IconButton(
              tooltip: 'Bersihkan percakapan',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () {
                setState(() => _messages.clear());
              },
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messages.isEmpty
                ? _buildEmptyState(textPrimary, textSecondary)
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 16,
                    ),
                    itemCount: _messages.length + (_isThinking ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (_isThinking && index == _messages.length) {
                        return _buildThinkingBubble(surfaceColor, textSecondary);
                      }
                      final msg = _messages[index];
                      final isLastBot =
                          msg.isBot && index == _messages.length - 1;
                      return _buildMessageItem(
                        msg,
                        isDark: isDark,
                        surfaceColor: surfaceColor,
                        textPrimary: textPrimary,
                        showSuggestions: isLastBot && !_isThinking,
                      );
                    },
                  ),
          ),

          // Input Chat Bar
          Container(
            padding: EdgeInsets.fromLTRB(
              14,
              10,
              14,
              MediaQuery.of(context).padding.bottom + 12,
            ),
            decoration: BoxDecoration(
              color: surfaceColor,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _inputController,
                    style: TextStyle(color: textPrimary, fontSize: 14),
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendMessage(),
                    decoration: InputDecoration(
                      hintText: 'Tulis pertanyaanmu di sini...',
                      hintStyle: TextStyle(color: textSecondary),
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF0F172A)
                          : const Color(0xFFF1F5F9),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF3B82F6)],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    onPressed: _isThinking ? null : () => _sendMessage(),
                    icon: const Icon(Icons.send_rounded, color: Colors.white),
                    tooltip: 'Kirim',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(Color textPrimary, Color textSecondary) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF2563EB), Color(0xFF38BDF8)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withValues(alpha: 0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: const Icon(
                Icons.alarm_rounded,
                size: 42,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Apa yang ingin anda tanyakan?',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tanyakan fitur JadwalKu, cek jadwalmu, tips belajar, atau pertanyaan umum lainnya.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: textSecondary),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageItem(
    _ChatMessage msg, {
    required bool isDark,
    required Color surfaceColor,
    required Color textPrimary,
    required bool showSuggestions,
  }) {
    final isBot = msg.isBot;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment:
            isBot ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment:
                isBot ? MainAxisAlignment.start : MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isBot) ...[
                Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFF2563EB), Color(0xFF38BDF8)],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.alarm_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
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
                        color:
                            Colors.black.withValues(alpha: isDark ? 0.2 : 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: _buildFormattedText(
                    msg.text,
                    isBot ? textPrimary : Colors.white,
                  ),
                ),
              ),
            ],
          ),
          if (showSuggestions && msg.suggestions.isNotEmpty) ...[
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 40),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: msg.suggestions.map((suggestion) {
                  return ActionChip(
                    label: Text(
                      suggestion,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.blue.shade700,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    backgroundColor: Colors.blue.withValues(alpha: 0.1),
                    side: BorderSide(color: Colors.blue.withValues(alpha: 0.25)),
                    onPressed: () => _sendMessage(suggestion),
                  );
                }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildThinkingBubble(Color surfaceColor, Color textSecondary) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF2563EB), Color(0xFF38BDF8)],
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.alarm_rounded,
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
              'JadwalKu AI sedang menjawab...',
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
}
