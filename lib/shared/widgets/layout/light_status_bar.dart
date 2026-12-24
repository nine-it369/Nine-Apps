import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// White status bar icons while [child] is behind the status bar. Screens without
/// it use the dark icons set in `app.dart`.
class LightStatusBar extends StatelessWidget {
  final Widget child;

  const LightStatusBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
        child: child,
      );
}
