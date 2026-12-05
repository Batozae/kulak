import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import '../utils/formatters.dart';

/// Input teks terpadu Kulak (Dokumen 05_FRONTEND Bagian 5.5).
/// Mendukung label, tampilan galat validasi per-field, varian PIN, dan varian nominal Rupiah.
class KTextField extends StatelessWidget {
  const KTextField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.errorText,
    this.isPin = false,
    this.isRupiah = false,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.autofocus = false,
    this.maxLength,
    this.keyboardType,
    this.inputFormatters,
    this.onChanged,
    this.onSubmitted,
    this.prefixIcon,
    this.suffixIcon,
    this.maxLines = 1,
  });

  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? errorText;
  final bool isPin;
  final bool isRupiah;
  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;
  final int? maxLength;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    TextInputType effectiveKeyboardType = keyboardType ?? TextInputType.text;
    List<TextInputFormatter> effectiveFormatters = inputFormatters ?? [];
    bool effectiveObscure = obscureText;
    TextAlign effectiveTextAlign = TextAlign.start;

    if (isPin) {
      effectiveKeyboardType = TextInputType.number;
      effectiveObscure = true;
      effectiveTextAlign = TextAlign.center;
      effectiveFormatters = [
        FilteringTextInputFormatter.digitsOnly,
        if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
        ...effectiveFormatters,
      ];
    } else if (isRupiah) {
      effectiveKeyboardType = TextInputType.number;
      effectiveTextAlign = TextAlign.right;
      effectiveFormatters = [
        RupiahInputFormatter(),
        ...effectiveFormatters,
      ];
    }

    Widget? effectivePrefix;
    if (isRupiah) {
      effectivePrefix = const Padding(
        padding: EdgeInsets.only(left: AppSpacing.md, right: AppSpacing.xs),
        child: Text(
          'Rp',
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      );
    } else if (prefixIcon != null) {
      effectivePrefix = prefixIcon;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: AppTextStyles.bodyBold.copyWith(
              color: enabled ? AppColors.text : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        TextField(
          controller: controller,
          enabled: enabled,
          readOnly: readOnly,
          autofocus: autofocus,
          obscureText: effectiveObscure,
          keyboardType: effectiveKeyboardType,
          textAlign: effectiveTextAlign,
          maxLines: effectiveObscure ? 1 : maxLines,
          maxLength: isPin ? maxLength : maxLength,
          inputFormatters: effectiveFormatters,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          style: AppTextStyles.body.copyWith(
            fontFeatures: (isPin || isRupiah)
                ? [FontFeature.tabularFigures()]
                : null,
            letterSpacing: isPin ? 8.0 : null,
          ),
          decoration: InputDecoration(
            hintText: hint,
            errorText: errorText,
            prefixIcon: effectivePrefix,
            prefixIconConstraints: isRupiah
                ? const BoxConstraints(minWidth: 0, minHeight: 0)
                : null,
            suffixIcon: suffixIcon,
            counterText: '',
          ),
        ),
      ],
    );
  }
}
