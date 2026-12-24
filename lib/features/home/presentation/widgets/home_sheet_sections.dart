import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../mall/domain/entities/mall_entities.dart';
import '../../../mall/presentation/blocs/mall_bloc.dart';
import '../../../mall/presentation/widgets/mall_shared_widgets.dart';
import '../../../profile/presentation/blocs/profile_bloc.dart';
import '../../domain/entities/home_cockpit_entity.dart';
import '../utils/home_formatters.dart';
import '../../../../shared/widgets/layout/section_title.dart';
import 'home_leaderboard_teaser_card.dart';

/// Curved sheet under the Home hero: greeting, search, activities,
/// leaderboard, promo, and best products.
class HomeSheetSections extends StatelessWidget {
  /// 24px to the eye: the links in the section titles add the rest.
  static const _sectionGap = SizedBox(height: AppSpacing.space3);

  final HomeCockpitSummaryEntity summary;

  const HomeSheetSections({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    void openLeaderboard() => _pushRoute(context, RouteNames.driveClubLeaderboard);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _GreetingRow(pointsBalance: summary.pointsBalance),
        const SizedBox(height: AppSpacing.space3),
        const _SearchBar(),
        _sectionGap,
        SectionTitle(
          'AKTIFITAS',
          action: 'Lihat Semua',
          onAction: () => _pushRoute(context, RouteNames.orderHistory),
        ),
        for (final (index, activity) in summary.activities.indexed) ...[
          if (index > 0) const SizedBox(height: AppSpacing.space3),
          _ActivityCard(activity: activity),
        ],
        _sectionGap,
        SectionTitle('LEADERBOARD', action: 'Buka Klasemen', onAction: openLeaderboard),
        HomeLeaderboardTeaserCard(teaser: summary.leaderboardTeaser, onTap: openLeaderboard),
        const _BestProductsSection(),
        const SizedBox(height: AppSpacing.dockBottomBuffer),
      ],
    );
  }
}

class _GreetingRow extends StatelessWidget {
  final int pointsBalance;

  const _GreetingRow({required this.pointsBalance});

  @override
  Widget build(BuildContext context) {
    final fullName = context.select((ProfileBloc bloc) => bloc.state.user.name).trim();
    final name = fullName.isEmpty ? 'Sobat Nine' : fullName.split(' ').first;
    final cartCount = context.select((MallBloc bloc) => bloc.state.cartTotalQuantity);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Hai, $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 2),
              NineSpringTap(
                onTap: () => _pushRoute(context, RouteNames.loyalty),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(TablerIcons.coin, size: 14, color: AppColors.gold),
                    const SizedBox(width: 8),
                    Text(
                      HomeFormatters.formatPoints(pointsBalance),
                      style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.space2),
        MallHeaderCartButton(
          count: cartCount,
          onTap: () => _pushRoute(context, RouteNames.mallCart),
        ),
      ],
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: NineSpringTap(
        onTap: () => _pushRoute(context, RouteNames.homeSearch),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: AppRadius.squircleRadius,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Row(
            children: [
              const Icon(TablerIcons.search, size: 16, color: AppColors.ink),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Cari produk, bengkel...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyCompact.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityCard extends StatelessWidget {
  final HomeActivityItemEntity activity;

  const _ActivityCard({required this.activity});

  @override
  Widget build(BuildContext context) {
    final (icon, route) = switch (activity.type) {
      HomeActivityType.mallOrder => (TablerIcons.truck_delivery, RouteNames.orderHistory),
      HomeActivityType.garageBooking => (TablerIcons.calendar_check, RouteNames.garage),
      HomeActivityType.eWarranty => (TablerIcons.shield_check, RouteNames.eWarranty),
    };
    return NineSpringTap(
      onTap: () => _pushRoute(context, route),
      child: BentoCard(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.surfaceSubtle,
                borderRadius: AppRadius.mdRadius,
              ),
              child: Icon(icon, size: 24, color: AppColors.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          activity.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelMedium
                              .copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 8),
                      NineTinyPill(
                        activity.statusLabel.toUpperCase(),
                        background: AppColors.infoBg,
                        foreground: AppColors.infoText,
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    activity.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Real Mall catalog items only; hidden while the catalog is empty or failed.
class _BestProductsSection extends StatelessWidget {
  const _BestProductsSection();

  void _open(BuildContext context, MallProductEntity product) {
    unawaited(HapticFeedback.lightImpact());
    unawaited(
      GoRouter.maybeOf(context)
          ?.push(RouteNames.mallProductDetailPath(product.id), extra: product),
    );
  }

  @override
  Widget build(BuildContext context) {
    final source = context.select(
      (MallBloc bloc) => bloc.state.popularProducts.isNotEmpty
          ? bloc.state.popularProducts
          : bloc.state.products,
    );
    if (source.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.space6),
      child: Column(
        children: [
          SectionTitle(
            'PRODUK TERBAIK',
            action: 'Lihat Semua',
            onAction: () => _goRoute(context, RouteNames.mall),
          ),
          MallProductGrid(
            products: source.take(2).toList(),
            onOpen: (product) => _open(context, product),
          ),
        ],
      ),
    );
  }
}

void _pushRoute(BuildContext context, String route) {
  unawaited(HapticFeedback.lightImpact());
  unawaited(GoRouter.maybeOf(context)?.push(route));
}

void _goRoute(BuildContext context, String route) {
  unawaited(HapticFeedback.lightImpact());
  GoRouter.maybeOf(context)?.go(route);
}
