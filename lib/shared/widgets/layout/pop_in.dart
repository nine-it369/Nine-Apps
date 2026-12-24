import 'package:flutter/material.dart';

/// Lets a child spring in once, each [order] a beat after the one before. Shows it
/// right away when the device asks for reduced motion.
class PopIn extends StatelessWidget {
  static const _beat = 60;
  static const _length = 340;

  final int order;
  final Widget child;

  const PopIn({super.key, this.order = 0, required this.child});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final delay = order * _beat;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: delay + _length),
      curve: Interval(delay / (delay + _length), 1, curve: Curves.easeOutBack),
      builder: (_, t, child) => Opacity(
        opacity: t.clamp(0, 1),
        child: Transform.scale(scale: 0.7 + 0.3 * t, child: child),
      ),
      child: child,
    );
  }
}
