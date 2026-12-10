import 'package:flutter/material.dart';
import 'package:nine_ui_app/nine_ui.dart';

/// Nine AutoSeries® Diffused Ambient Shadow Tokens
/// Synchronized with `docs/style-guide.md` §5 and `NineShadows`.
class AppShadows {
  AppShadows._();

  static const List<BoxShadow> bentoCard = [
    BoxShadow(
      color: Color(0x0A000000),
      blurRadius: 18,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> floatingDock = NineShadows.dock;

  static const List<BoxShadow> limeGlow = [
    BoxShadow(
      color: Color(0x598DC63F),
      blurRadius: 18,
      offset: Offset(0, 6),
    ),
  ];

  static const List<BoxShadow> obsidianElevated = NineShadows.obsidian;
}
