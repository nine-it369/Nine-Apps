import 'package:flutter/material.dart';
import 'package:nine_ui_app/nine_ui.dart';

/// Bridge pointing to official Design System [NineCard] from `D:\nine ui apps`
class BentoCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? borderColor;

  const BentoCard({
    super.key,
    required this.child,
    this.padding,
    this.onTap,
    this.backgroundColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return NineCard(
      radius: NineCardRadius.bento,
      variant: NineCardVariant.defaultCard,
      interactive: onTap != null,
      onTap: onTap,
      child: Material(
        color: Colors.transparent,
        child: Padding(
          padding: padding ?? const EdgeInsets.all(16),
          child: child,
        ),
      ),
    );
  }
}
