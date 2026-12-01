import 'package:flutter/material.dart';
import 'package:nine_ui_app/nine_ui.dart';

/// Legacy bridge pointing to official Design System [NineButton.secondary] from `D:\nine ui apps`
class NineSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final double? width;
  final double height;

  const NineSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.width,
    this.height = 48,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width ?? double.infinity,
      child: NineButton.secondary(
        text: label,
        onPressed: onPressed,
        loading: isLoading,
        block: width == null || width == double.infinity,
        leadingIcon: icon != null ? Icon(icon, size: 18) : null,
        size: height >= 52 ? NineSize.lg : (height <= 38 ? NineSize.sm : NineSize.md),
        rounded: NineRounded.pill,
      ),
    );
  }
}
