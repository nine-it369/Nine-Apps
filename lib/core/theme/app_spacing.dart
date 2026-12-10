/// Nine AutoSeries® 8pt Universal Grid Spacing Tokens
/// Mirrors `docs/style-guide.md` §3.1 and `NineSpacing` in `package:nine_ui_app`.
class AppSpacing {
  AppSpacing._();

  static const double space1 = 4.0;
  static const double space2 = 8.0;
  static const double space3 = 12.0;
  static const double space4 = 16.0;
  static const double space5 = 20.0;
  static const double space6 = 24.0;
  static const double space8 = 32.0;
  static const double space12 = 48.0;
  static const double space28 = 112.0;

  /// Standard lateral screen gutter (16px)
  static const double screenGutter = space4;

  /// Vertical rhythm between major sections (24px)
  static const double sectionGap = space6;

  /// List / card vertical gap (12px)
  static const double listGap = space3;

  /// Ergonomic touch target minimum (48px)
  static const double touchTargetMin = space12;

  /// Bottom clearance above Floating Navigation Dock (112px)
  static const double dockBottomBuffer = space28;
}
