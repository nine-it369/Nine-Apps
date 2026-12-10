import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/driveclub_entity.dart';
import '../blocs/driveclub_bloc.dart';
import '../blocs/driveclub_event.dart';
import '../blocs/driveclub_state.dart';
import '../utils/home_formatters.dart';
import '../widgets/home_coming_soon_state.dart';

/// SCR-DC: Nine DriveClub™ National Leaderboard (`screen-driveclub-leaderboard`).
/// Adheres to Dual-Tone Modern Enterprise HIG with zero BackdropFilter.
class DriveClubLeaderboardScreen extends StatelessWidget {
  const DriveClubLeaderboardScreen({super.key});

  void _closeScreen(BuildContext context) {
    unawaited(HapticFeedback.lightImpact());
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      unawaited(Navigator.of(context).maybePop());
    }
  }

  void _openShareSheet(BuildContext context, DriveClubState state) {
    final user = state.currentUserEntry;
    if (user == null) return;
    unawaited(HapticFeedback.lightImpact());
    final categoryLabel =
        state.selectedCategory == DriveClubCategory.mobil ? 'Mobil' : 'Motor';
    final shareSummary =
        'Peringkat #${user.rank} Nine DriveClub ($categoryLabel) • ${user.vehicleName} • ${HomeFormatters.formatKm(user.distanceKm)}';

    unawaited(
      NineBottomSheet.show<void>(
        context: context,
        title: 'Bagikan Peringkat DriveClub',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.space4),
              decoration: BoxDecoration(
                color: AppColors.obsidian,
                borderRadius: AppRadius.cardRadius,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'NINE DRIVECLUB™',
                    style: AppTextStyles.labelSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space2),
                  Text(
                    'Peringkat #${user.rank} Kategori $categoryLabel',
                    style: AppTextStyles.h3.copyWith(color: AppColors.textInverse),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${user.name} • ${user.vehicleName} (${HomeFormatters.formatKm(user.distanceKm)})',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textInverse.withValues(alpha: 0.78),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.space4),
            NineButton.obsidian(
              text: 'Salin Ringkasan Prestasi',
              block: true,
              leadingIcon: const Icon(
                TablerIcons.copy,
                size: 16,
                color: AppColors.primary,
              ),
              onPressed: () {
                unawaited(Clipboard.setData(ClipboardData(text: shareSummary)));
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Ringkasan peringkat disalin ke clipboard')),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: BlocBuilder<DriveClubBloc, DriveClubState>(
          builder: (context, state) {
            if (state.status == DriveClubLoadStatus.unavailable) {
              return HomeComingSoonState(
                message: state.errorMessage ?? 'Nine DriveClub segera hadir.',
                onBack: () => _closeScreen(context),
              );
            }
            if (state.status == DriveClubLoadStatus.error && state.leaderboard == null) {
              return Center(
                child: NineErrorState(
                  title: 'Klasemen Belum Tersedia',
                  message: state.errorMessage ?? 'Gagal memuat klasemen DriveClub.',
                  onRetry: () =>
                      context.read<DriveClubBloc>().add(const LoadDriveClubEvent()),
                ),
              );
            }

            final leaderboard = state.leaderboard;
            if (leaderboard == null) {
              return const NineScreenLoading(message: 'Memuat klasemen nasional...');
            }

            final remainingDays =
                HomeFormatters.formatSeasonRemainingDays(leaderboard.seasonEndsAt);
            final entries = state.activeEntries;
            final podiumEntries = entries.take(3).toList();
            final rankListEntries = entries.skip(3).toList();
            final currentUser = state.currentUserEntry;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenGutter,
                AppSpacing.space2,
                AppSpacing.screenGutter,
                AppSpacing.space8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NinePageHeader(
                    title: 'Klasemen Nasional',
                    subtitle: '$remainingDays menuju final musim',
                    onBackPressed: () => _closeScreen(context),
                    trailing: NineButton.obsidian(
                      text: 'Share',
                      size: NineSize.sm,
                      leadingIcon: const Icon(
                        TablerIcons.share,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      onPressed: () => _openShareSheet(context, state),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space4),
                  _SeasonRewardBanner(leaderboard: leaderboard),
                  const SizedBox(height: AppSpacing.space5),
                  NineSegmentedControl<DriveClubCategory>(
                    selectedValue: state.selectedCategory,
                    options: const [
                      NineSegmentOption(
                        value: DriveClubCategory.mobil,
                        label: 'Mobil',
                        icon: TablerIcons.car,
                      ),
                      NineSegmentOption(
                        value: DriveClubCategory.motor,
                        label: 'Motor',
                        icon: TablerIcons.motorbike,
                      ),
                    ],
                    onChanged: (category) {
                      unawaited(HapticFeedback.lightImpact());
                      context
                          .read<DriveClubBloc>()
                          .add(SelectDriveClubCategoryEvent(category));
                    },
                  ),
                  const SizedBox(height: AppSpacing.space5),
                  const NineSectionHeader(title: 'Podium 3 Teratas'),
                  const SizedBox(height: AppSpacing.space3),
                  if (podiumEntries.length == 3) _TopThreePodium(entries: podiumEntries),
                  const SizedBox(height: AppSpacing.space5),
                  const NineSectionHeader(title: 'Peringkat 4 – 10'),
                  const SizedBox(height: AppSpacing.space3),
                  ...rankListEntries.map(
                    (entry) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.space2),
                      child: _LeaderboardRankRow(entry: entry),
                    ),
                  ),
                  if (currentUser != null) ...[
                    const SizedBox(height: AppSpacing.space2),
                    _CurrentUserStandingCard(entry: currentUser),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SeasonRewardBanner extends StatelessWidget {
  final DriveClubLeaderboardEntity leaderboard;

  const _SeasonRewardBanner({required this.leaderboard});

  @override
  Widget build(BuildContext context) {
    final remaining = leaderboard.seasonEndsAt.difference(DateTime.now());
    final safeDuration = remaining.isNegative ? Duration.zero : remaining;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.obsidian,
        borderRadius: AppRadius.cardRadius,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 112,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/leaderboard_november_banner.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                  errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.obsidian),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        AppColors.obsidian,
                        AppColors.obsidian.withValues(alpha: 0.8),
                        AppColors.obsidian.withValues(alpha: 0.15),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.space4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Hadiah 10 Besar',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.h3.copyWith(
                                color: AppColors.textInverse,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.space2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: NineCountdownTimer(
                              duration: safeDuration,
                              showHours: true,
                              prefixLabel: 'Sisa',
                            ),
                          ),
                        ],
                      ),
                      Text(
                        '${leaderboard.seasonName} • Tantangan telemetri resmi Nine AutoSeries',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textInverse.withValues(alpha: 0.78),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space3,
              AppSpacing.space1,
              AppSpacing.space3,
              AppSpacing.space3,
            ),
            child: Row(
              children: [
                Expanded(
                  child: _RewardTierTile(
                    icon: TablerIcons.crown,
                    tierLabel: 'Top 1 – 3',
                    reward: leaderboard.topThreeReward,
                    bonus: leaderboard.topThreeBonus,
                    accentColor: AppColors.gold,
                  ),
                ),
                const SizedBox(width: AppSpacing.space2),
                Expanded(
                  child: _RewardTierTile(
                    icon: TablerIcons.medal,
                    tierLabel: 'Top 4 – 10',
                    reward: leaderboard.topTenReward,
                    bonus: leaderboard.topTenBonus,
                    accentColor: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardTierTile extends StatelessWidget {
  final IconData icon;
  final String tierLabel;
  final String reward;
  final String bonus;
  final Color accentColor;

  const _RewardTierTile({
    required this.icon,
    required this.tierLabel,
    required this.reward,
    required this.bonus,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.space3),
      decoration: BoxDecoration(
        color: AppColors.obsidianSurface,
        borderRadius: AppRadius.squircleRadius,
        border: Border.all(color: accentColor.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: accentColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  tierLabel.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 10,
                    color: accentColor,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            reward,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelMedium.copyWith(
              fontSize: 13,
              color: AppColors.textInverse,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            bonus,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: 10.5,
              color: AppColors.textInverse.withValues(alpha: 0.72),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopThreePodium extends StatelessWidget {
  final List<DriveClubEntryEntity> entries;

  const _TopThreePodium({required this.entries});

  @override
  Widget build(BuildContext context) {
    // Visual order: #2 left, #1 center elevated, #3 right
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(child: _PodiumColumn(entry: entries[1], isFirst: false)),
        const SizedBox(width: AppSpacing.space2),
        Expanded(child: _PodiumColumn(entry: entries[0], isFirst: true)),
        const SizedBox(width: AppSpacing.space2),
        Expanded(child: _PodiumColumn(entry: entries[2], isFirst: false)),
      ],
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  final DriveClubEntryEntity entry;
  final bool isFirst;

  const _PodiumColumn({required this.entry, required this.isFirst});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.space2,
        vertical: isFirst ? AppSpacing.space4 : AppSpacing.space3,
      ),
      decoration: BoxDecoration(
        color: isFirst ? AppColors.obsidian : AppColors.surface,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: isFirst ? AppColors.primary : AppColors.borderSubtle,
          width: isFirst ? 1.5 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isFirst)
            const Padding(
              padding: EdgeInsets.only(bottom: 4),
              child: Icon(TablerIcons.crown, size: 16, color: AppColors.gold),
            ),
          Container(
            width: isFirst ? 44 : 38,
            height: isFirst ? 44 : 38,
            decoration: BoxDecoration(
              color: isFirst ? AppColors.primary : AppColors.surfaceSubtle,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              entry.initials,
              style: AppTextStyles.mono.copyWith(
                fontSize: isFirst ? 14 : 12,
                fontWeight: FontWeight.w800,
                color: AppColors.obsidian,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.space2),
          Text(
            '#${entry.rank}',
            style: AppTextStyles.mono.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: isFirst ? AppColors.primary : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            entry.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.labelMedium.copyWith(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: isFirst ? AppColors.textInverse : AppColors.textPrimary,
            ),
          ),
          Text(
            entry.vehicleName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              fontSize: 10,
              color: isFirst
                  ? AppColors.textInverse.withValues(alpha: 0.72)
                  : AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            HomeFormatters.formatKm(entry.distanceKm),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.mono.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: isFirst ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardRankRow extends StatelessWidget {
  final DriveClubEntryEntity entry;

  const _LeaderboardRankRow({required this.entry});

  @override
  Widget build(BuildContext context) {
    return NineCard(
      padding: NineCardPadding.sm,
      child: Row(
        children: [
          SizedBox(
            width: 28,
            child: Text(
              '#${entry.rank}',
              textAlign: TextAlign.center,
              style: AppTextStyles.mono.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.space2),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: AppRadius.mdRadius,
            ),
            alignment: Alignment.center,
            child: Text(
              entry.initials,
              style: AppTextStyles.mono.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  '${entry.vehicleName} • ${entry.city}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.space2),
          Text(
            HomeFormatters.formatKm(entry.distanceKm),
            style: AppTextStyles.mono.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrentUserStandingCard extends StatelessWidget {
  final DriveClubEntryEntity entry;

  const _CurrentUserStandingCard({required this.entry});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.space3),
      decoration: BoxDecoration(
        color: AppColors.successBg,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.primary, width: 1.5),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 32,
            child: Text(
              '#${entry.rank}',
              textAlign: TextAlign.center,
              style: AppTextStyles.mono.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.successText,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.space2),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary,
              borderRadius: AppRadius.mdRadius,
            ),
            alignment: Alignment.center,
            child: Text(
              entry.initials,
              style: AppTextStyles.mono.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: AppColors.obsidian,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  '${entry.vehicleName} • ${entry.city}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 11,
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
                HomeFormatters.formatKm(entry.distanceKm),
                style: AppTextStyles.mono.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.successText,
                ),
              ),
              const SizedBox(height: 2),
              const NineStatusPill(
                label: 'Kamu',
                surface: NineStatusSurface.soft,
                borderless: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
