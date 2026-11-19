import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Logo resmi Kulak (Dokumen 05_FRONTEND Bagian 5.4 & 5.5).
/// Menampilkan monogram SVG (warna penuh atau mono) dan teks wordmark opsional via Flutter Text.
class KLogo extends StatelessWidget {
  const KLogo({
    super.key,
    this.size = 48,
    this.withWordmark = false,
    this.isMono = false,
  });

  final double size;
  final bool withWordmark;
  final bool isMono;

  static const String _markAsset = 'assets/brand/kulak_mark.svg';
  static const String _markMonoAsset = 'assets/brand/kulak_mark.svg';

  @override
  Widget build(BuildContext context) {
    final assetPath = isMono ? _markMonoAsset : _markAsset;

    final mark = SvgPicture.asset(
      assetPath,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );

    if (!withWordmark) {
      return mark;
    }

    final wordmarkStyle = AppTextStyles.screenTitle.copyWith(
      fontSize: (size * 0.52).clamp(16.0, 36.0),
      color: isMono ? AppColors.text : AppColors.secondary,
      letterSpacing: -0.5,
    );

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        mark,
        SizedBox(width: size * 0.2),
        Text('Kulak', style: wordmarkStyle),
      ],
    );
  }
}
