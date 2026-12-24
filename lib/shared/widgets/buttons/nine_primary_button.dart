import 'package:flutter/material.dart';
import 'package:nine_ui_app/nine_ui.dart';

/// Legacy bridge pointing to official Design System [NineButton] from `D:\nine ui apps`
class NinePrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final double? width;
  final double height;

  const NinePrimaryButton({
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
      child: NineButton(
        text: label,
        onPressed: onPressed,
        loading: isLoading,
        block: width == null || width == double.infinity,
        leadingIcon: icon != null ? Icon(icon, size: 18) : null,
        variant: NineButtonVariant.obsidian,
        size: height >= 52 ? NineSize.lg : (height <= 38 ? NineSize.sm : NineSize.md),
        rounded: NineRounded.pill,
      ),
    );
  }
}
