import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

enum GlassVariant {
  /// Untuk sheet & dialog: lebih pekat (~0.85) agar teks formulir tetap terbaca.
  sheet,

  /// Untuk bottom navigation: lebih transparan (~0.6).
  navigation,
}

/// Kontainer kaca transparan minimalis (Dokumen 05_FRONTEND Bagian 5.2).
/// Dipakai khusus untuk bottom navigation dan bottom sheet/dialog (maks 2 BackdropFilter aktif).
/// Memiliki flag [blur] untuk fallback tanpa blur (putih 92%).
class GlassContainer extends StatelessWidget {
  const GlassContainer({
    super.key,
    required this.child,
    this.blur = true,
    this.variant = GlassVariant.sheet,
    this.borderRadius,
    this.padding,
    this.margin,
    this.width,
    this.height,
  });

  final Widget child;
  final bool blur;
  final GlassVariant variant;
  final BorderRadius? borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final effectiveRadius =
        borderRadius ?? BorderRadius.circular(AppSpacing.radiusSheet);

    if (!blur) {
      return Container(
        width: width,
        height: height,
        margin: margin,
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.glassBackgroundSolid,
          borderRadius: effectiveRadius,
          border: Border.all(color: AppColors.glassBorder, width: 1),
        ),
        child: child,
      );
    }

    final (topAlpha, bottomAlpha) = switch (variant) {
      GlassVariant.sheet => (0.88, 0.78),
      GlassVariant.navigation => (0.66, 0.54),
    };

    return Container(
      width: width,
      height: height,
      margin: margin,
      padding: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        borderRadius: effectiveRadius,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.85),
            Colors.white.withValues(alpha: 0.25),
          ],
        ),
      ),
      child: ClipRRect(
        borderRadius: effectiveRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: effectiveRadius,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white.withValues(alpha: topAlpha),
                  Colors.white.withValues(alpha: bottomAlpha),
                ],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}
