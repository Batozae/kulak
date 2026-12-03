import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Chip filter standar Kulak dengan varian default (tint secondary), solid, dan danger.
class KFilterChip extends StatelessWidget {
  const KFilterChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
    this.isSolid = false,
    this.isDanger = false,
  });

  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final IconData? icon;
  final bool isSolid;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final Color activeColor = isDanger ? AppColors.danger : AppColors.secondary;
    final Color selectedBg = isSolid
        ? activeColor
        : activeColor.withValues(alpha: 0.14);
    final Color selectedFg = isSolid ? AppColors.field : activeColor;

    return ChoiceChip(
      avatar: icon != null
          ? Icon(
              icon,
              size: 16,
              color: selected ? selectedFg : AppColors.textMuted,
            )
          : null,
      label: Text(label),
      selected: selected,
      onSelected: onSelected,
      showCheckmark: false,
      selectedColor: selectedBg,
      backgroundColor: AppColors.surface,
      side: BorderSide(
        color: selected ? activeColor : AppColors.outline,
      ),
      labelStyle: AppTextStyles.captionBold.copyWith(
        color: selected ? selectedFg : AppColors.text,
      ),
    );
  }
}
