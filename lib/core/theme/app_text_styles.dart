import 'package:flutter/material.dart';
import 'app_colors.dart';

/// Instrument Sans text styles on the iOS text-style scale of Apple's Human
/// Interface Guidelines (size/leading at the default Dynamic Type setting).
///
/// Nothing is smaller than 11, the HIG minimum. Hierarchy comes from size first,
/// then weight (400 body, 600 labels, 700 titles), then colour.
/// Digits are tabular, so prices, codes and timers do not jump.
class AppTextStyles {
  AppTextStyles._();

  static const String fontFamily = 'InstrumentSans';

  static const _regular = FontWeight.w400;
  static const _medium = FontWeight.w500;
  static const _semibold = FontWeight.w600;
  static const _bold = FontWeight.w700;

  static TextStyle _style(
    double size,
    double leading,
    FontWeight weight, {
    Color? color = AppColors.textPrimary,
    double? tracking,
  }) =>
      TextStyle(
        fontFamily: fontFamily,
        fontSize: size,
        height: leading / size,
        fontWeight: weight,
        color: color,
        letterSpacing: tracking,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  // Titles
  static final TextStyle h1 = _style(28, 34, _bold, tracking: -0.4);
  static final TextStyle h2 = _style(22, 28, _bold, tracking: -0.3);
  static final TextStyle h3 = _style(17, 22, _bold);
  static final TextStyle titleMedium = _style(16, 21, _semibold);

  // Reading text
  static final TextStyle bodyLarge = _style(16, 21, _regular);
  static final TextStyle bodyMedium = _style(15, 20, _regular, color: AppColors.textSecondary);
  static final TextStyle bodyCompact = _style(13, 18, _regular, color: AppColors.textSecondary);
  static final TextStyle bodySmall = _style(12, 16, _medium, color: AppColors.textMuted);
  static final TextStyle caption = _style(11, 14, _medium, color: AppColors.textMuted);

  // Labels and controls
  static final TextStyle labelLarge = _style(15, 20, _semibold);
  static final TextStyle labelMedium = _style(13, 18, _semibold);
  static final TextStyle labelSmall = _style(11, 14, _semibold);
  static final TextStyle button = _style(15, 20, _semibold, color: null);

  /// Uppercase eyebrow above a value.
  static final TextStyle microHeader =
      _style(11, 14, _bold, color: AppColors.textMuted, tracking: 0.6);

  /// Uppercase title of a section or card.
  static final TextStyle sectionTitle = _style(13, 18, _bold, tracking: 0.5);

  // Numbers
  static final TextStyle tabularLarge = _style(17, 22, _bold);
  static final TextStyle tabularMedium = _style(15, 20, _bold);
  static final TextStyle tabularSmall = _style(12, 16, _bold);
  static final TextStyle tabularXs = _style(11, 14, _bold);

  /// Codes: SPK, orders, vouchers, device IDs. No colour, so it follows its parent.
  static final TextStyle mono = _style(13, 18, _semibold, color: null, tracking: 0.2);
  static final TextStyle monoLarge = _style(17, 22, _bold, color: null, tracking: 0.8);
}
