import 'package:flutter/material.dart';

/// Centers an empty or error message, and lets it scroll when large text makes it
/// taller than the screen.
class CenteredMessage extends StatelessWidget {
  final Widget child;

  const CenteredMessage({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: child),
      );
}
