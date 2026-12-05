import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// Memformat angka rupiah tanpa prefix "Rp " untuk nilai awal input (contoh: 10000 -> "10.000").
String formatRupiahInput(int amount) {
  return NumberFormat('#,##0', 'id_ID').format(amount < 0 ? 0 : amount);
}

/// Mengurai teks input rupiah terformat ("1.000.000") menjadi integer polos (`1000000`).
/// Mengembalikan `null` bila kosong atau tidak mengandung digit.
int? parseRupiahInput(String text) {
  final digits = text.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) return null;
  return int.tryParse(digits);
}

/// TextInputFormatter untuk kolom uang rupiah:
/// hanya digit, pemisah ribuan titik, kursor tetap di akhir, kosong tetap kosong.
class RupiahInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final parsed = int.tryParse(digits);
    if (parsed == null) return oldValue;

    final formatted = formatRupiahInput(parsed);
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

/// Memformat nilai integer mata uang rupiah menjadi string dengan format standar Indonesia.
/// Contoh: 12500 -> "Rp 12.500", 0 -> "Rp 0", -12500 -> "-Rp 12.500".
String formatRupiah(int amount) {
  final formatter = NumberFormat('#,##0', 'id_ID');
  if (amount < 0) {
    return '-Rp ${formatter.format(amount.abs())}';
  }
  return 'Rp ${formatter.format(amount)}';
}

/// Memformat [DateTime] menjadi format tanggal standar Indonesia (contoh: "19 Nov 2026").
String formatDate(DateTime dateTime) {
  try {
    return DateFormat('d MMM yyyy', 'id_ID').format(dateTime);
  } catch (_) {
    return DateFormat('d MMM yyyy').format(dateTime);
  }
}

/// Memformat [DateTime] menjadi format tanggal dan waktu standar Indonesia (contoh: "19 Nov 2026, 09:45").
String formatDateTime(DateTime dateTime) {
  try {
    return DateFormat('d MMM yyyy, HH:mm', 'id_ID').format(dateTime);
  } catch (_) {
    return DateFormat('d MMM yyyy, HH:mm').format(dateTime);
  }
}

/// Memformat [DateTime] menjadi waktu relatif ringkas dalam bahasa Indonesia.
String formatRelativeTime(DateTime dateTime, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  final diff = reference.difference(dateTime.toLocal());
  if (diff.inSeconds < 60) {
    return 'Baru saja';
  }
  if (diff.inMinutes < 60) {
    return '${diff.inMinutes} menit lalu';
  }
  if (diff.inHours < 24) {
    return '${diff.inHours} jam lalu';
  }
  if (diff.inDays < 7) {
    return '${diff.inDays} hari lalu';
  }
  return formatDateTime(dateTime.toLocal());
}
