import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';

/// 44px glass button for the dark headers.
class HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const HeaderIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        child: Material(
          color: AppColors.textInverse.withValues(alpha: 0.12),
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.squircleRadius,
            side: BorderSide(color: AppColors.textInverse.withValues(alpha: 0.16)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              unawaited(HapticFeedback.lightImpact());
              onTap();
            },
            child: SizedBox.square(
              dimension: 44,
              child: Icon(icon, size: 20, color: AppColors.textInverse),
            ),
          ),
        ),
      ),
    );
  }
}
