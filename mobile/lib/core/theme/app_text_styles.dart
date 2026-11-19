import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Tipografi Kulak (Dokumen 05_FRONTEND Bagian 5.3).
/// Skala teks terdefinisi, mendukung tabular figures untuk angka/mata uang.
abstract final class AppTextStyles {
  static const String fontFamily = 'PlusJakartaSans';

  // Judul layar: 22 / 700
  static const TextStyle screenTitle = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 22,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
    height: 1.27,
  );

  // Judul seksi: 16 / 600
  static const TextStyle sectionTitle = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
    height: 1.37,
  );

  // Isi teks utama: 14 / 400
  static const TextStyle body = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 14,
    fontWeight: FontWeight.w400,
    color: AppColors.text,
    height: 1.43,
  );

  // Isi teks tebal: 14 / 600
  static const TextStyle bodyBold = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
    height: 1.43,
  );

  // Keterangan / teks bantu: 12 / 400
  static const TextStyle caption = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 12,
    fontWeight: FontWeight.w400,
    color: AppColors.textMuted,
    height: 1.33,
  );

  // Keterangan tebal / badge: 12 / 600
  static const TextStyle captionBold = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 12,
    fontWeight: FontWeight.w600,
    color: AppColors.text,
    height: 1.33,
  );

  // Total belanja: 28 / 700 dengan tabular figures
  static const TextStyle totalAmount = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 28,
    fontWeight: FontWeight.w700,
    color: AppColors.text,
    height: 1.2,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  // Label tombol: 16 / 700 (bold)
  static const TextStyle button = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 16,
    fontWeight: FontWeight.w700,
    color: AppColors.field,
  );

  // Label tombol primer: >= 18 px, bold 700
  static const TextStyle buttonPrimary = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.field,
  );

  // Label tombol sekunder: 14 / 600
  static const TextStyle buttonSecondary = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontSize: 14,
    fontWeight: FontWeight.w600,
    color: AppColors.secondary,
  );

  // Gaya dasar tabular figures untuk angka kuantitas / uang
  static const TextStyle tabularFigures = TextStyle(
    fontFamily: 'PlusJakartaSans',
    fontFeatures: [FontFeature.tabularFigures()],
  );
}
