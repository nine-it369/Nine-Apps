import 'package:flutter/material.dart';

/// Content that eases in once. Give it a new key to play it again. Shows the
/// content right away when the device asks for reduced motion.
class FadeSlideIn extends StatelessWidget {
  final Widget child;

  const FadeSlideIn({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(16 * (1 - t), 0), child: child),
      ),
      child: child,
    );
  }
}
