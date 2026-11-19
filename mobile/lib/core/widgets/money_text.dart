import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatters.dart';

/// Widget untuk menampilkan nilai nominal uang rupiah dengan tabular figures (Dokumen 05_FRONTEND Bagian 5.3 & 5.5).
class MoneyText extends StatelessWidget {
  const MoneyText({
    super.key,
    required this.amount,
    this.style,
    this.textAlign = TextAlign.right,
    this.maxLines = 1,
    this.overflow = TextOverflow.ellipsis,
  });

  final int amount;
  final TextStyle? style;
  final TextAlign textAlign;
  final int maxLines;
  final TextOverflow overflow;

  @override
  Widget build(BuildContext context) {
    final baseStyle = style ?? AppTextStyles.bodyBold;
    final effectiveStyle = baseStyle.copyWith(
      color: baseStyle.color ?? AppColors.text,
      fontFeatures: [
        ...?baseStyle.fontFeatures,
        const FontFeature.tabularFigures(),
      ],
    );

    return Text(
      formatRupiah(amount),
      style: effectiveStyle,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
