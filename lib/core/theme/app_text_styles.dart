import 'package:flutter/material.dart';
import 'package:nine_ui_app/nine_ui.dart';
import 'app_colors.dart';

/// App typography (style-guide.md §Tipografi), zero runtime downloads:
/// - UI text: Plus Jakarta Sans bundled in `nine_ui_app` + tabular figures.
/// - [mono]: JetBrains Mono bundled in this app (SPK codes, slots, lat/lng, vouchers).
class AppTextStyles {
  AppTextStyles._();

  /// Package that declares the Plus Jakarta Sans font assets.
  static const String _uiFontPackage = 'nine_ui_app';
  static const String _monoFontFamily = 'JetBrainsMono';

  static TextStyle _sans({
    required double fontSize,
    required FontWeight fontWeight,
    Color? color,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: NineTypography.fontFamily,
        package: _uiFontPackage,
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
        letterSpacing: letterSpacing,
        fontFeatures: NineTypography.tabularFigures,
      );

  static TextStyle get h1 => _sans(
        fontSize: 24,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
        letterSpacing: -0.5,
      );

  static TextStyle get h2 => _sans(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
        letterSpacing: -0.3,
      );

  static TextStyle get h3 => _sans(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      );

  static TextStyle get titleMedium => _sans(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: AppColors.textPrimary,
      );

  static TextStyle get bodyLarge => _sans(
        fontSize: 15,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
      );

  static TextStyle get bodyMedium => _sans(
        fontSize: 13,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
      );

  static TextStyle get bodySmall => _sans(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
      );

  static TextStyle get caption => _sans(
        fontSize: 10,
        fontWeight: FontWeight.w500,
        color: AppColors.textMuted,
      );

  /// 12px secondary body copy for dense cards (service/package descriptions).
  static TextStyle get bodyCompact => _sans(
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: AppColors.textSecondary,
      );

  static TextStyle get labelLarge => _sans(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      );

  static TextStyle get labelMedium => _sans(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      );

  static TextStyle get labelSmall => _sans(
        fontSize: 10,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      );

  static TextStyle get microHeader => _sans(
        fontSize: 10,
        fontWeight: FontWeight.w800,
        color: AppColors.textMuted,
        letterSpacing: 0.7,
      );

  static TextStyle get button => _sans(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.1,
      );

  /// JetBrains Mono 12/600 for SPK tickets (`BK-2026-XXXX`), slots, lat/lng, vouchers.
  static TextStyle get mono => const TextStyle(
        fontFamily: _monoFontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.2,
        fontFeatures: NineTypography.tabularFigures,
      );

  /// JetBrains Mono 16/700 for hero SPK ticket numbers.
  static TextStyle get monoLarge => const TextStyle(
        fontFamily: _monoFontFamily,
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: 1,
        fontFeatures: NineTypography.tabularFigures,
      );

  static TextStyle get tabularLarge => _sans(
        fontSize: 16,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      );

  static TextStyle get tabularMedium => _sans(
        fontSize: 14,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      );

  static TextStyle get tabularSmall => _sans(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      );

  static TextStyle get tabularXs => _sans(
        fontSize: 10,
        fontWeight: FontWeight.w800,
        color: AppColors.textPrimary,
      );
}
