import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';

/// Title of a section, with an optional [subtitle], [badge], link
/// ([action] with [onAction]) and [trailing] widget.
class SectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? badge;
  final String action;
  final VoidCallback? onAction;
  final Widget? trailing;

  const SectionTitle(
    this.title, {
    super.key,
    this.subtitle,
    this.badge,
    this.action = 'Lihat Semua',
    this.onAction,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Next to a lone title, the 48px touch height of the link is the gap.
      padding: EdgeInsets.only(bottom: onAction == null || subtitle != null ? 12 : 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(title, style: AppTextStyles.sectionTitle),
                    ),
                    ?badge,
                  ],
                ),
                if (subtitle case final subtitle?) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
          if (onAction != null)
            Semantics(
              button: true,
              child: InkWell(
                onTap: onAction,
                borderRadius: AppRadius.smRadius,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.only(left: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        action,
                        style: AppTextStyles.labelMedium.copyWith(color: AppColors.limeText),
                      ),
                      const SizedBox(width: 4),
                      const Icon(TablerIcons.chevron_right, size: 16, color: AppColors.limeText),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
