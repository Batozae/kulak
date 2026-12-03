import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Helper standar untuk menampilkan SnackBar singkat tanpa action.
void showAppSnack(
  BuildContext context,
  String message, {
  bool isError = true,
  bool neutral = false,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(message),
      backgroundColor: neutral
          ? null
          : (isError ? AppColors.danger : AppColors.success),
    ),
  );
}
