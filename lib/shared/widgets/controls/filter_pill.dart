import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';

/// One choice in a row of filters. 36px tall, with the 48px touch area Android and
/// iOS both ask for.
class FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// For use on the dark headers.
  final bool onDark;

  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final (background, foreground) = switch ((onDark, selected)) {
      (true, true) => (AppColors.surface, AppColors.ink),
      (false, true) => (AppColors.ink, AppColors.textInverse),
      (true, false) => (AppColors.textInverse.withValues(alpha: 0.14), AppColors.textInverse),
      (false, false) => (AppColors.surface, AppColors.ink),
    };
    return Semantics(
      selected: selected,
      child: FilledButton(
        onPressed: () {
          unawaited(HapticFeedback.selectionClick());
          onTap();
        },
        style: FilledButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          side: onDark || selected ? null : const BorderSide(color: AppColors.border),
          minimumSize: const Size(48, 36),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          tapTargetSize: MaterialTapTargetSize.padded,
          visualDensity: VisualDensity.standard,
          textStyle: AppTextStyles.labelMedium,
        ),
        child: Text(label),
      ),
    );
  }
}
