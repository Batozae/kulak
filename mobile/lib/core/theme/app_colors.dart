import 'package:flutter/material.dart';

/// Token warna Kulak (Fase 5, Dokumen 05_FRONTEND Bagian 5.1 & 5.2).
/// Nordic Teal & Terracotta theme. Mode terang saja.
abstract final class AppColors {
  // Latar utama (Warm Linen), ~60%
  static const Color background = Color(0xFFF7F5F0);

  // Kartu data, panel daftar belanja (Sand Beige), ~30%
  static const Color surface = Color(0xFFECE8DF);

  // Garis tepi kartu/field, pemisah
  static const Color outline = Color(0xFFD9D3C7);

  // Isi input field
  static const Color field = Color(0xFFFFFFFF);

  // Aksi utama (Burnt Terracotta): Bayar, Selesaikan, ~10%
  static const Color primary = Color(0xFFC85A32);

  // Tombol sekunder, tab/ikon aktif, tautan, badge diskon (Deep Petrol Teal)
  static const Color secondary = Color(0xFF164E63);

  // Teks utama dan angka transaksi (Ink Slate)
  static const Color text = Color(0xFF1E242B);

  // Teks bantu
  static const Color textMuted = Color(0xFF5B6670);

  // Sukses, stok aman
  static const Color success = Color(0xFF2F6F4F);

  // Galat, void, stok habis
  static const Color danger = Color(0xFF9F1D35);

  // Tint colors (12% opacity untuk badge/highlight)
  static const Color secondaryTint = Color(0x1F164E63);
  static const Color successTint = Color(0x1F2F6F4F);
  static const Color dangerTint = Color(0x1F9F1D35);

  // Glass tokens (Bagian 5.2)
  // Isi putih 70% dengan blur
  static const Color glassBackground = Color(0xB3FFFFFF);
  // Border putih 60%
  static const Color glassBorder = Color(0x99FFFFFF);
  // Isi putih 92% tanpa blur (fallback bila CanvasKit lambat)
  static const Color glassBackgroundSolid = Color(0xEBFFFFFF);

  // Transparan
  static const Color transparent = Colors.transparent;
}
