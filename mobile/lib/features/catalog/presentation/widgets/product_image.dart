import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';

/// Widget tampilan foto produk dengan penanganan URL absolut/relatif,
/// placeholder icon, dan log galat hanya pada [kDebugMode] (Dokumen 02 Bagian 4).
class ProductImage extends StatelessWidget {
  const ProductImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.iconSize = 28,
    this.fit = BoxFit.cover,
  });

  final String? imageUrl;
  final double? width;
  final double? height;
  final double iconSize;
  final BoxFit fit;

  /// Memastikan URL foto produk berbentuk absolut.
  /// Bila respons hanya menyertakan path relatif, digabungkan dengan base URL backend.
  static String? resolveUrl(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) return null;
    final trimmed = rawUrl.trim();

    // Sudah berupa URL absolut
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }

    try {
      final baseUri = Uri.parse(AppConfig.apiBaseUrl);
      final origin = baseUri.hasScheme && baseUri.host.isNotEmpty
          ? '${baseUri.scheme}://${baseUri.host}${baseUri.hasPort ? ':${baseUri.port}' : ''}'
          : '';

      if (trimmed.startsWith('/api/')) {
        return '$origin$trimmed';
      } else if (trimmed.startsWith('/')) {
        if (trimmed.startsWith('/media/')) {
          return '$origin/api$trimmed';
        }
        return '$origin$trimmed';
      } else if (trimmed.startsWith('media/')) {
        return '$origin/api/$trimmed';
      } else {
        final base = AppConfig.apiBaseUrl.endsWith('/')
            ? AppConfig.apiBaseUrl
            : '${AppConfig.apiBaseUrl}/';
        return Uri.parse(base).resolve(trimmed).toString();
      }
    } catch (_) {
      return trimmed;
    }
  }

  @override
  Widget build(BuildContext context) {
    final resolvedUrl = resolveUrl(imageUrl);
    if (resolvedUrl == null) {
      return Center(
        child: Icon(
          Icons.inventory_2_outlined,
          color: AppColors.textMuted,
          size: iconSize,
        ),
      );
    }

    return Image.network(
      resolvedUrl,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (context, error, stackTrace) {
        if (kDebugMode) {
          debugPrint('Gagal memuat foto produk ($resolvedUrl): $error');
        }
        return Center(
          child: Icon(
            Icons.inventory_2_outlined,
            color: AppColors.textMuted,
            size: iconSize,
          ),
        );
      },
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return const Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        );
      },
    );
  }
}
