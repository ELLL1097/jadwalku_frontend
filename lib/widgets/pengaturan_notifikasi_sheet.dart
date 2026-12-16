import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/reminder_service.dart';
import '../services/reminder_sound.dart';

class NotifikasiSettings {
  final bool enabled;
  final int menitSebelum;
  final int ulangCount;
  final String ringtone;

  const NotifikasiSettings({
    required this.enabled,
    required this.menitSebelum,
    required this.ulangCount,
    required this.ringtone,
  });

  NotifikasiSettings copyWith({
    bool? enabled,
    int? menitSebelum,
    int? ulangCount,
    String? ringtone,
  }) {
    return NotifikasiSettings(
      enabled: enabled ?? this.enabled,
      menitSebelum: menitSebelum ?? this.menitSebelum,
      ulangCount: ulangCount ?? this.ulangCount,
      ringtone: ringtone ?? this.ringtone,
    );
  }
}

class PengaturanNotifikasiSheet extends StatefulWidget {
  final NotifikasiSettings initialSettings;
  final bool isDark;

  const PengaturanNotifikasiSheet({
    super.key,
    required this.initialSettings,
    required this.isDark,
  });

  @override
  State<PengaturanNotifikasiSheet> createState() =>
      _PengaturanNotifikasiSheetState();
}

class _PengaturanNotifikasiSheetState
    extends State<PengaturanNotifikasiSheet> {
  late bool _enabled;
  late TextEditingController _menitController;
  late int _menitSebelum;
  late int _ulangCount;
  late String _ringtone;
  String? _errorUlang;

  static const List<String> _ringtones = [
    'Chime Soft',
    'Bubble Pop',
    'Bell Crisp',
    'Pulse Alert',
  ];

  @override
  void initState() {
    super.initState();
    _enabled = widget.initialSettings.enabled;
    _menitSebelum = widget.initialSettings.menitSebelum.clamp(1, 60);
    _ulangCount = widget.initialSettings.ulangCount.clamp(1, 5);
    _ringtone = _ringtones.contains(widget.initialSettings.ringtone)
        ? widget.initialSettings.ringtone
        : _ringtones.first;
    _menitController = TextEditingController(text: '$_menitSebelum');
    _validasiUlang();
  }

  void _onMenitChanged(String value) {
    final parsed = int.tryParse(value);
    if (parsed == null) return;

    int clamped = parsed;
    if (parsed > 60) {
      clamped = 60;
      _menitController.value = TextEditingValue(
        text: '60',
        selection: const TextSelection.collapsed(offset: 2),
      );
    } else if (parsed < 1) {
      clamped = 1;
    }

    setState(() {
      _menitSebelum = clamped;
      _validasiUlang();
    });
  }

  void _validasiUlang() {
    if (_ulangCount > _menitSebelum) {
      _errorUlang = 'pengingat hanya akan aktif 1 maksimal 1 menit sekali';
    } else {
      _errorUlang = null;
    }
  }

  String _formatIntervalMenit() {
    final List<String> titik = [];
    for (int i = 0; i < _ulangCount; i++) {
      final double sisaMenit =
          _menitSebelum - (i * (_menitSebelum / _ulangCount));
      final String labelAngka = sisaMenit % 1 == 0
          ? sisaMenit.toInt().toString()
          : sisaMenit.toStringAsFixed(1).replaceAll('.', ',');
      titik.add('menit ke-$labelAngka');
    }
    return titik.join(' → ');
  }

  void _simpan() {
    if (_menitController.text.trim().isEmpty) {
      setState(() {
        _menitSebelum = 15;
        _menitController.text = '15';
      });
    }
    if (_ulangCount > _menitSebelum) {
      setState(() {
        _errorUlang = 'pengingat hanya akan aktif 1 maksimal 1 menit sekali';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('pengingat hanya akan aktif 1 maksimal 1 menit sekali'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    Navigator.pop(
      context,
      NotifikasiSettings(
        enabled: _enabled,
        menitSebelum: _menitSebelum,
        ulangCount: _ulangCount,
        ringtone: _ringtone,
      ),
    );
  }

  @override
  void dispose() {
    _menitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.isDark ? const Color(0xFF1E293B) : Colors.white;
    final textColor = widget.isDark ? Colors.white : const Color(0xFF0F172A);
    final subColor = widget.isDark ? Colors.grey.shade400 : Colors.grey.shade600;

    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pengaturan Notifikasi',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 12),

            // Radio button Aktif / Nonaktif Notifikasi Pengingat
            Row(
              children: [
                Expanded(
                  child: RadioListTile<bool>(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Aktif', style: TextStyle(color: textColor)),
                    value: true,
                    groupValue: _enabled,
                    onChanged: (val) {
                      if (val != null) setState(() => _enabled = val);
                    },
                  ),
                ),
                Expanded(
                  child: RadioListTile<bool>(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Nonaktif', style: TextStyle(color: textColor)),
                    value: false,
                    groupValue: _enabled,
                    onChanged: (val) {
                      if (val != null) setState(() => _enabled = val);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Input menit sebelum masuk (maks 60) + label "menit" tetap
            Text(
              'Ingatkan Sebelum Jadwal (Maks. 60 Menit)',
              style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _menitController,
                    enabled: _enabled,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: _onMenitChanged,
                    style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
                    decoration: InputDecoration(
                      hintText: '1 - 60',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: widget.isDark
                        ? const Color(0xFF334155)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'menit',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Pengingat berulang (1 - 5)
            Text(
              'Pengingat Berulang (Pilih 1 - 5 Kali)',
              style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: List.generate(5, (i) {
                final angka = i + 1;
                final dipilih = _ulangCount == angka;
                return ChoiceChip(
                  label: Text('$angka'),
                  selected: dipilih,
                  onSelected: _enabled
                      ? (_) {
                          setState(() {
                            _ulangCount = angka;
                            _validasiUlang();
                          });
                        }
                      : null,
                );
              }),
            ),
            if (_errorUlang != null) ...[
              const SizedBox(height: 6),
              Text(
                _errorUlang!,
                style: const TextStyle(color: Colors.red, fontSize: 12),
              ),
            ],
            const SizedBox(height: 8),
            Text(
              'Jadwal pengingat: ${_formatIntervalMenit()}',
              style: TextStyle(fontSize: 12, color: subColor),
            ),
            const SizedBox(height: 16),

            // Pilihan Nada Dering singkat ala chat + tombol Tes Suara
            Text(
              'Nada Dering Notifikasi',
              style: TextStyle(fontWeight: FontWeight.w600, color: textColor),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _ringtone,
                    dropdownColor: bgColor,
                    style: TextStyle(color: textColor),
                    decoration: InputDecoration(
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    items: _ringtones
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: _enabled
                        ? (val) {
                            if (val != null) {
                              setState(() => _ringtone = val);
                              ReminderSound.preview(val);
                            }
                          }
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 54,
                  child: OutlinedButton.icon(
                    onPressed: _enabled
                        ? () {
                            ReminderSound.preview(_ringtone);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Memutar nada: $_ringtone'),
                                duration: const Duration(seconds: 1),
                              ),
                            );
                          }
                        : null,
                    icon: const Icon(Icons.volume_up_rounded, size: 20),
                    label: const Text('Tes'),
                    style: OutlinedButton.styleFrom(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (kIsWeb) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.blue.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.blue.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: Colors.blue.shade600,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Mode Chrome: Biarkan tab JadwalKu terbuka & tidak di-mute agar nada dering pengingat berbunyi otomatis saat jadwal mendekat.',
                        style: TextStyle(fontSize: 11.5, color: subColor),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _simpan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Simpan Pengaturan',
                  style: TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            if (_enabled) ...[
              const SizedBox(height: 8),
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    final previewSettings = NotifikasiSettings(
                      enabled: true,
                      menitSebelum: _menitSebelum,
                      ulangCount: _ulangCount,
                      ringtone: _ringtone,
                    );
                    Navigator.pop(context, previewSettings);
                    Future.delayed(const Duration(milliseconds: 250), () {
                      ReminderService.instance.triggerTestReminder(
                        settings: previewSettings,
                      );
                    });
                  },
                  icon: const Icon(Icons.notifications_active_outlined, size: 18),
                  label: const Text('Simpan & Uji Alarm Pengingat Sekarang'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}