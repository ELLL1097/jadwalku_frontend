import 'package:flutter/services.dart';

/// TextInputFormatter khusus waktu format `HH:mm`.
/// - Hanya menerima angka (maksimal 4 digit).
/// - Otomatis menambahkan `:` setelah digit ke-2.
///   Contoh: `1000` -> `10:00`, `083` -> `08:3`, `12345` -> `12:34`.
class TimeTextInputFormatter extends TextInputFormatter {
  const TimeTextInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Ambil hanya digit angka dan batasi maksimal 4 digit
    String digits = newValue.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 4) {
      digits = digits.substring(0, 4);
    }

    // Jika user menekan backspace tepat setelah ":", hapus digit sebelum ":"
    if (oldValue.text.length == 3 &&
        oldValue.text.endsWith(':') &&
        newValue.text.length == 2) {
      digits = digits.substring(0, digits.length - 1);
    }

    final formatted = formatDigits(digits);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }

  /// Format string angka (0–4 digit) menjadi format `HH:mm`.
  static String formatDigits(String rawDigits) {
    final digits = rawDigits.replaceAll(RegExp(r'\D'), '');
    final limited = digits.length > 4 ? digits.substring(0, 4) : digits;
    if (limited.length <= 2) {
      return limited;
    }
    return '${limited.substring(0, 2)}:${limited.substring(2)}';
  }

  /// Normalisasi nilai waktu dari database (misal `08:00:00` atau `8:00`)
  /// menjadi format `HH:mm`.
  static String normalizeInitial(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final cleaned = raw.trim().replaceAll('.', ':');
    final parts = cleaned.split(':');
    if (parts.length >= 2) {
      final h = parts[0].replaceAll(RegExp(r'\D'), '');
      final m = parts[1].replaceAll(RegExp(r'\D'), '');
      if (h.isNotEmpty && m.isNotEmpty) {
        final hh = h.padLeft(2, '0');
        final mm = m.padLeft(2, '0');
        return '${hh.substring(hh.length - 2)}:${mm.substring(0, mm.length >= 2 ? 2 : mm.length)}';
      }
    }
    return formatDigits(raw);
  }

  /// Validator jam valid format `HH:mm` (00–23 untuk jam, 00–59 untuk menit).
  static String? validate(String? value, String label) {
    final trimmed = (value ?? '').trim();
    if (trimmed.isEmpty) {
      return '$label wajib diisi';
    }
    if (!RegExp(r'^\d{2}:\d{2}$').hasMatch(trimmed)) {
      return '$label harus berformat HH:mm (contoh: 08:00)';
    }

    final parts = trimmed.split(':');
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);

    if (hour == null || hour < 0 || hour > 23) {
      return 'Jam pada $label harus antara 00–23';
    }
    if (minute == null || minute < 0 || minute > 59) {
      return 'Menit pada $label harus antara 00–59';
    }

    return null;
  }
}
