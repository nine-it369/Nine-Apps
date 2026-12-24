import 'package:flutter/material.dart';

/// Nine AutoSeries® Official Design Tokens — Colors
/// Synchronized with `docs/style-guide.md`, `docs/Agents.md`, and `package:nine_ui_app`.
class AppColors {
  AppColors._();

  // Signature Brand Colors
  static const Color primary = Color(0xFF8DC63F); // Nine Lime Green
  static const Color primaryDark = Color(0xFF76A834);
  static const Color primaryHover = Color(0xFF7CB337);
  static const Color primaryLight = Color(0xFFE6F3D4);
  static const Color primaryTint = Color(0xFFF4F9EC);

  /// Primary CTA, active tab and active chip fill in the prototype.
  static const Color ink = Color(0xFF231F20);
  static const Color limeText = Color(0xFF166534); // Green copy on white (totals, active hints)
  static const Color limeWash = Color(0xFFF6FBF0); // Selected option background

  // Surface & Canvas. Screens are white by product decision: cards stand out by
  // their hairline border and soft shadow, not by a grey page behind them.
  static const Color obsidian = Color(0xFF141518); // Rich Smoked Obsidian
  /// Modal barrier: slate-900 @ 45% (matches `NineInfoDetailSheet`), never pure black.
  static const Color scrim = Color(0x730F172A);
  static const Color obsidianSurface = ink;
  static const Color headerCarbon = Color(0xFF14171A);
  static const Color headerCircuit = Color(0xFF12171C);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color canvas = surface;

  /// Panel inside a card, set apart by its border.
  static const Color surfaceMuted = surface;

  /// Photo backdrop while loading.
  static const Color surfaceStudio = Color(0xFFFAFAFA);

  /// Small accents only: icon tiles, tags, skeletons. Never a page or a field.
  static const Color surfaceSubtle = Color(0xFFF5F5F7);

  // Border & Dividers
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderSubtle = Color(0x14000000);
  static const Color brandLightGrey = Color(0xFFD1D3D4);

  // Text
  static const Color textPrimary = Color(0xFF231F20);
  static const Color textSecondary = Color(0xFF58595B);
  /// 5:1 on white, above the 4.5:1 minimum for small text.
  static const Color textMuted = Color(0xFF6E6E73);
  static const Color dockInactiveGrey = Color(0xFF6E6E73);
  static const Color textInverse = Color(0xFFFFFFFF);

  // Semantic Status & Accents (Borderless Pastel Tags)
  static const Color danger = Color(0xFFED1C24);
  static const Color error = Color(0xFFED1C24);
  static const Color errorSurface = Color(0xFFFEE2E2);
  static const Color dangerBg = Color(0xFFFEE2E2);
  static const Color dangerText = Color(0xFFB91C1C);

  static const Color success = Color(0xFF15803D);
  static const Color successBg = Color(0xFFECFDF5);
  static const Color successText = Color(0xFF047857);
  static const Color primarySurface = Color(0xFFE6F3D4);

  static const Color warning = Color(0xFFF59E0B);
  static const Color warningBg = Color(0xFFFFFBEB);
  static const Color warningSurface = Color(0xFFFEF3C7);
  static const Color warningText = Color(0xFFB45309);

  static const Color info = Color(0xFF4366B0);
  static const Color infoBg = Color(0xFFEFF6FF);
  static const Color infoSurface = Color(0xFFE0E7FF);
  static const Color infoText = Color(0xFF1D4ED8);

  static const Color gold = Color(0xFFBA983D);
  static const Color goldBg = Color(0xFFFEF9C3);
  static const Color goldText = Color(0xFF854D0E);

  // Washes behind the coloured icons (NineArt).
  static const Color amberWash = Color(0xFFFFF3D6);
  static const Color coralWash = Color(0xFFFFE9E4);
  static const Color blueWash = Color(0xFFE4EEFF);
  static const Color violetWash = Color(0xFFEDE8FF);
  static const Color tealWash = Color(0xFFDDF7F3);
}
