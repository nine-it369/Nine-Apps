import 'package:flutter/material.dart';
import 'package:nine_ui_app/nine_ui.dart';
import 'app_colors.dart';

/// App typography. All UI and numeric/telemetry text uses the bundled
/// Plus Jakarta Sans font from `nine_ui_app` with OpenType tabular figures
/// (`font-variant-numeric: tabular-nums` / `"tnum" 1`), zero runtime downloads.
class AppTextStyles {
  AppTextStyles._();

  static TextStyle _sans({
    required double fontSize,
    required FontWeight fontWeight,
    Color? color,
    double? letterSpacing,
  }) =>
      TextStyle(
        fontFamily: NineTypography.fontFamily,
        package: NineTypography.fontPackage,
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

  /// Tabular numeric style (`tnum` = 1) for prices, SPK codes, odometers, timers.
  static TextStyle get mono => _sans(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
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
