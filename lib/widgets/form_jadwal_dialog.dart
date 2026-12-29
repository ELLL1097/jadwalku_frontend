import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../utils/time_input_formatter.dart';

class FormJadwalDialog extends StatefulWidget {
  final int userId;
  final Map<String, dynamic>? jadwalLama;

  const FormJadwalDialog({
    super.key,
    required this.userId,
    this.jadwalLama,
  });

  @override
  State<FormJadwalDialog> createState() => _FormJadwalDialogState();
}

class _FormJadwalDialogState extends State<FormJadwalDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _namaMapelController;
  late final TextEditingController _jamMulaiController;
  late final TextEditingController _jamSelesaiController;
  late final TextEditingController _ruanganController;
  late final TextEditingController _pengajarController;
  late String? _hariTerpilih;
  bool _isSaving = false;

  static const List<String> _hariList = [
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
    final jadwal = widget.jadwalLama;
    _namaMapelController = TextEditingController(
      text: jadwal?['nama_mapel']?.toString() ?? '',
    );
    _jamMulaiController = TextEditingController(
      text: TimeTextInputFormatter.normalizeInitial(
        jadwal?['jam_mulai']?.toString(),
      ),
    );
    _jamSelesaiController = TextEditingController(
      text: TimeTextInputFormatter.normalizeInitial(
        jadwal?['jam_selesai']?.toString(),
      ),
    );
    _ruanganController = TextEditingController(
      text: jadwal?['ruangan']?.toString() ?? '',
    );
    _pengajarController = TextEditingController(
      text: jadwal?['pengajar']?.toString() ?? '',
    );
    final hariLama = jadwal?['hari']?.toString();
    _hariTerpilih = _hariList.contains(hariLama) ? hariLama : null;
  }

  @override
  void dispose() {
    _namaMapelController.dispose();
    _jamMulaiController.dispose();
    _jamSelesaiController.dispose();
    _ruanganController.dispose();
    _pengajarController.dispose();
    super.dispose();
  }

  Future<void> _simpanJadwal() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isSaving = true;
    });

    final payload = <String, dynamic>{
      'user_id': widget.userId,
      'nama_mapel': _namaMapelController.text.trim(),
      'hari': _hariTerpilih,
      'jam_mulai': _jamMulaiController.text.trim(),
      'jam_selesai': _jamSelesaiController.text.trim(),
      'ruangan': _ruanganController.text.trim(),
      'pengajar': _pengajarController.text.trim(),
    };

    final jadwalLama = widget.jadwalLama;
    final berhasil = jadwalLama == null
        ? await ApiService.createJadwal(payload)
        : await ApiService.updateJadwal(
            int.parse(jadwalLama['id'].toString()),
            payload,
          );

    if (!mounted) return;
    if (berhasil) {
      Navigator.of(context).pop(true);
      return;
    }

    setState(() {
      _isSaving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Gagal menyimpan jadwal. Silakan coba lagi.'),
        backgroundColor: Colors.red,
      ),
    );
  }

  Widget _buildTextField(
    TextEditingController controller,
    String label, {
    String? hintText,
  }) {
    return TextFormField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        border: const OutlineInputBorder(),
      ),
      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return '$label wajib diisi';
        }
        return null;
      },
    );
  }

  Widget _buildTimeField(
    TextEditingController controller,
    String label, {
    required String hintText,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: const [TimeTextInputFormatter()],
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        helperText: 'Ketik 4 angka saja (contoh: 1000 → 10:00)',
        prefixIcon: const Icon(Icons.access_time_rounded, size: 20),
        border: const OutlineInputBorder(),
      ),
      validator: (value) => TimeTextInputFormatter.validate(value, label),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.jadwalLama != null;

    return AlertDialog(
      title: Text(isEditing ? 'Edit Jadwal' : 'Tambah Jadwal'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildTextField(_namaMapelController, 'Nama Pelajaran'),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _hariTerpilih,
                decoration: const InputDecoration(
                  labelText: 'Hari',
                  border: OutlineInputBorder(),
                ),
                items: _hariList
                    .map(
                      (hari) => DropdownMenuItem(
                        value: hari,
                        child: Text(hari),
                      ),
                    )
                    .toList(),
                onChanged: _isSaving
                    ? null
                    : (hari) {
                        setState(() {
                          _hariTerpilih = hari;
                        });
                      },
                validator: (value) =>
                    value == null ? 'Hari wajib dipilih' : null,
              ),
              const SizedBox(height: 12),
              _buildTimeField(
                _jamMulaiController,
                'Jam Mulai',
                hintText: 'Contoh: 08:00',
              ),
              const SizedBox(height: 12),
              _buildTimeField(
                _jamSelesaiController,
                'Jam Selesai',
                hintText: 'Contoh: 09:30',
              ),
              const SizedBox(height: 12),
              _buildTextField(_ruanganController, 'Ruangan'),
              const SizedBox(height: 12),
              _buildTextField(_pengajarController, 'Pengajar'),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),
        ElevatedButton(
          onPressed: _isSaving ? null : _simpanJadwal,
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(isEditing ? 'Simpan' : 'Tambah'),
        ),
      ],
    );
  }
}
