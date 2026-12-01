import 'package:intl/intl.dart';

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
