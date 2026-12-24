import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_text_styles.dart';

/// Layout shared by the device previews on Home: a full-bleed [background], round
/// [actions] on the right, and one [panel] with the facts.
class HeroStage extends StatelessWidget {
  /// Height of the page sheet that covers the bottom of the stage.
  static const sheetOverlap = 28.0;

  final Widget background;
  final Widget? center;
  final Widget? leading;
  final List<Widget> actions;
  final Widget panel;

  const HeroStage({
    super.key,
    required this.background,
    required this.panel,
    this.center,
    this.leading,
    this.actions = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        background,
        // Keeps the status bar and the pills readable on a bright picture.
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.center,
                colors: [Color(0xB3141518), Color(0x00141518)],
              ),
            ),
          ),
        ),
        ?center,
        Positioned(
          left: AppSpacing.screenGutter,
          right: AppSpacing.screenGutter,
          bottom: sheetOverlap + AppSpacing.space3,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(alignment: Alignment.bottomLeft, heightFactor: 1, child: leading),
                  ),
                  const SizedBox(width: AppSpacing.space2),
                  Column(spacing: AppSpacing.space2, children: actions),
                ],
              ),
              const SizedBox(height: AppSpacing.space2),
              panel,
            ],
          ),
        ),
      ],
    );
  }
}

/// Dark bar with the main facts of a device. Opens the device when tapped.
class HeroPanel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  /// Short state in the brand colour, for example "Parkir".
  final String? status;

  /// Thin bar under the text, 0 to 1.
  final double? progress;

  /// Replaces the arrow.
  final Widget? trailing;
  final VoidCallback onTap;

  const HeroPanel({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.status,
    this.progress,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.textInverse.withValues(alpha: 0.72);
    return Material(
      color: AppColors.obsidian.withValues(alpha: 0.94),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.heroRadius,
        side: BorderSide(color: AppColors.textInverse.withValues(alpha: 0.12)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ShaderMask(
                            shaderCallback: (bounds) => LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              stops: const [0.0, 0.88, 1.0],
                              colors: [
                                AppColors.textInverse,
                                AppColors.textInverse,
                                AppColors.textInverse.withValues(alpha: 0),
                              ],
                            ).createShader(bounds),
                            blendMode: BlendMode.dstIn,
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              child: Padding(
                                padding: const EdgeInsets.only(right: 12),
                                child: Text(
                                  title,
                                  maxLines: 1,
                                  style: AppTextStyles.labelLarge
                                      .copyWith(color: AppColors.textInverse),
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (status != null) ...[
                          const SizedBox(width: 8),
                          Text(
                            status!,
                            style: AppTextStyles.labelMedium.copyWith(color: AppColors.primary),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Text(
                        subtitle,
                        maxLines: 1,
                        style: AppTextStyles.bodySmall.copyWith(color: muted),
                      ),
                    ),
                    if (progress != null) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        borderRadius: AppRadius.pillRadius,
                        backgroundColor: AppColors.textInverse.withValues(alpha: 0.16),
                        color: AppColors.primary,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ?? Icon(TablerIcons.chevron_right, size: 18, color: muted),
            ],
          ),
        ),
      ),
    );
  }
}

/// Round 44px button over a preview. Lime while [isActive].
class HeroHudButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final bool isActive;
  final bool isBusy;

  const HeroHudButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isActive = false,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    final foreground = isActive ? AppColors.obsidian : AppColors.textInverse;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        child: NineSpringTap(
          onTap: isBusy ? null : onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: isActive ? AppColors.primary : AppColors.obsidian.withValues(alpha: 0.94),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.textInverse.withValues(alpha: 0.16)),
            ),
            child: isBusy
                ? Padding(
                    padding: const EdgeInsets.all(12),
                    child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
                  )
                : Icon(icon, size: 18, color: foreground),
          ),
        ),
      ),
    );
  }
}

/// Small label over a preview with a coloured dot, for example "Live".
class HeroBadge extends StatelessWidget {
  final String label;
  final Color dotColor;

  const HeroBadge(this.label, {super.key, required this.dotColor});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.obsidian.withValues(alpha: 0.94),
          borderRadius: AppRadius.pillRadius,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
            const SizedBox(width: 8),
            Text(label, style: AppTextStyles.labelMedium.copyWith(color: AppColors.textInverse)),
          ],
        ),
      );
}
