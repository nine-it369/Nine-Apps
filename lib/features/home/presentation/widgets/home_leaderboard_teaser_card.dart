import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/home_cockpit_entity.dart';
import '../utils/home_formatters.dart';

/// Compact DriveClub Leaderboard teaser card on the Home curved sheet.
class HomeLeaderboardTeaserCard extends StatelessWidget {
  final HomeLeaderboardTeaserEntity teaser;
  final VoidCallback onTap;

  const HomeLeaderboardTeaserCard({
    super.key,
    required this.teaser,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return NineCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _LeaderAvatar(initials: teaser.leaderInitials),
              const SizedBox(width: AppSpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            teaser.leaderName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelMedium.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        NineStatusPill(
                          label: teaser.categoryLabel,
                          tone: NineTone.warning,
                          surface: NineStatusSurface.soft,
                          borderless: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${teaser.leaderVehicle} • ${HomeFormatters.formatKm(teaser.leaderDistanceKm)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    'KAMU',
                    style: AppTextStyles.labelSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '#${teaser.userRank}',
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.successText,
                        ),
                      ),
                      const SizedBox(width: 2),
                      const Icon(
                        TablerIcons.chevron_right,
                        size: 14,
                        color: AppColors.textMuted,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space3),
          const Divider(height: 1, color: AppColors.borderSubtle),
          const SizedBox(height: AppSpacing.space2),
          Row(
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: AppColors.warningBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  TablerIcons.flame,
                  size: 13,
                  color: AppColors.warningText,
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              Expanded(
                child: Text(
                  teaser.rewardHeadline,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.successText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LeaderAvatar extends StatelessWidget {
  final String initials;

  const _LeaderAvatar({required this.initials});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.obsidian,
            borderRadius: AppRadius.squircleRadius,
          ),
          alignment: Alignment.center,
          child: Text(
            initials,
            style: AppTextStyles.mono.copyWith(
              color: AppColors.textInverse,
              fontWeight: FontWeight.w800,
              fontSize: 14,
            ),
          ),
        ),
        Positioned(
          top: -4,
          right: -4,
          child: Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              color: AppColors.warningText,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.surface, width: 1.5),
            ),
            child: const Icon(
              TablerIcons.crown,
              size: 11,
              color: AppColors.textInverse,
            ),
          ),
        ),
      ],
    );
  }
}
