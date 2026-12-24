import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:nine_ui_app/nine_ui.dart';
import 'app_colors.dart';
import 'app_radius.dart';
import 'app_shadows.dart';
import 'app_text_styles.dart';

class AppTheme {
  AppTheme._();

  /// Official Nine AutoSeries® Theme Extension overriding `NineThemeData`
  /// with exact the prototype (`design/index.html`) tokens.
  static const NineThemeData nineExtension = NineThemeData(
    brightness: Brightness.light,
    preset: NineThemePreset.light,
    primary: AppColors.primary,
    primaryHover: AppColors.primaryHover,
    primaryActive: AppColors.primaryDark,
    primaryTint: AppColors.primaryLight,
    obsidian: AppColors.obsidian,
    obsidianSurface: AppColors.obsidianSurface,
    canvas: AppColors.canvas,
    cardBackground: AppColors.surface,
    cardMuted: AppColors.surfaceMuted,
    cardSubtle: AppColors.surfaceSubtle,
    surfaceStudio: AppColors.surfaceStudio,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.dockInactiveGrey,
    textOnPrimary: AppColors.textPrimary,
    textOnObsidian: AppColors.textInverse,
    borderDefault: AppColors.border,
    borderSubtle: AppColors.borderSubtle,
    borderStrong: AppColors.brandLightGrey,
    divider: AppColors.border,
    danger: AppColors.danger,
    dangerBg: AppColors.dangerBg,
    dangerText: AppColors.dangerText,
    success: AppColors.success,
    successBg: AppColors.successBg,
    successText: AppColors.successText,
    warning: AppColors.warning,
    warningBg: AppColors.warningBg,
    warningText: AppColors.warningText,
    info: AppColors.info,
    infoBg: AppColors.infoBg,
    infoText: AppColors.infoText,
    stageDark: AppColors.obsidian,
    prefersBorderlessTags: true,
    cardShadows: AppShadows.bentoCard,
    dockShadows: AppShadows.floatingDock,
  );

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      fontFamily: AppTextStyles.fontFamily,
      scaffoldBackgroundColor: AppColors.canvas,
      canvasColor: AppColors.canvas,
      cardColor: AppColors.surface,
      primaryColor: AppColors.primary,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.obsidian,
        surface: AppColors.surface,
        error: AppColors.danger,
        onPrimary: AppColors.textPrimary,
        onSecondary: AppColors.textInverse,
        onSurface: AppColors.textPrimary,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        titleTextStyle: AppTextStyles.h2,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.textInverse),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.mdRadius),
        insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        elevation: 0,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadius.sheet),
          ),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.ink,
          foregroundColor: AppColors.textInverse,
          elevation: 0,
          // Never an infinite width: that breaks buttons inside a Row.
          minimumSize: const Size(64, 48),
          shape: const StadiumBorder(),
          textStyle: AppTextStyles.button,
        ),
      ),
      // Fields draw their own shell (NineInput, NineFormField). A global outline here
      // would draw a second box inside every one of them.
      inputDecorationTheme: InputDecorationTheme(
        filled: false,
        border: InputBorder.none,
        hintStyle: AppTextStyles.bodyMedium.copyWith(color: AppColors.textMuted),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.surface,
        labelStyle: AppTextStyles.labelMedium,
        shape: const StadiumBorder(),
        side: const BorderSide(color: AppColors.border),
      ),
      extensions: const <ThemeExtension<dynamic>>[nineExtension],
    );
  }
}
