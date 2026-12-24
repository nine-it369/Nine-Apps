import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../mall/domain/entities/mall_entities.dart';
import '../../../mall/presentation/blocs/mall_bloc.dart';
import '../../../mall/presentation/widgets/mall_shared_widgets.dart';
import '../../../profile/presentation/blocs/profile_bloc.dart';
import '../../domain/entities/home_cockpit_entity.dart';
import '../utils/home_formatters.dart';
import '../../../../shared/widgets/layout/pop_in.dart';
import '../../../../shared/widgets/layout/section_title.dart';
import '../../../../shared/widgets/media/nine_art.dart';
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
        const _GreetingRow(),
        const SizedBox(height: AppSpacing.space3),
        const _SearchBar(),
        const SizedBox(height: AppSpacing.space4),
        const _QuickActions(),
        const SizedBox(height: AppSpacing.space4),
        const _ServiceBanner(),
        _sectionGap,
        SectionTitle(
          'Aktivitas',
          action: 'Lihat Semua',
          onAction: () => _pushRoute(context, RouteNames.orderHistory),
        ),
        BentoCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (index, activity) in summary.activities.indexed) ...[
                if (index > 0) const Divider(height: 1, indent: 76, color: AppColors.border),
                _ActivityRow(activity: activity),
              ],
            ],
          ),
        ),
        _sectionGap,
        SectionTitle('Leaderboard', action: 'Buka Klasemen', onAction: openLeaderboard),
        HomeLeaderboardTeaserCard(teaser: summary.leaderboardTeaser, onTap: openLeaderboard),
        const _BestProductsSection(),
        const SizedBox(height: AppSpacing.dockBottomBuffer),
      ],
    );
  }
}

class _GreetingRow extends StatelessWidget {
  const _GreetingRow();

  @override
  Widget build(BuildContext context) {
    final user = context.select((ProfileBloc bloc) => bloc.state.user);
    final fullName = user.name.trim();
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
                    const NineArtImage(NineArt.coin, size: 18),
                    const SizedBox(width: 6),
                    Text(
                      HomeFormatters.formatPoints(user.nineKoinBalance),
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
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: nineFieldDecoration(),
          child: Row(
            children: [
              const Icon(TablerIcons.search, size: 18, color: AppColors.primaryDark),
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

/// Shortcuts to the services customers open most.
class _QuickActions extends StatelessWidget {
  static const _items = [
    (NineArt.booking, 'Booking', RouteNames.garage),
    (NineArt.spk, 'Cek SPK', RouteNames.ticketLookup),
    (NineArt.voucher, 'Voucher', RouteNames.vouchers),
    (NineArt.warranty, 'E-Warranty', RouteNames.eWarranty),
  ];

  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (index, (art, label, route)) in _items.indexed)
          Expanded(
            child: PopIn(
              order: index,
              child: InkWell(
              onTap: () => _pushRoute(context, route),
              borderRadius: AppRadius.cardRadius,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    NineArtTile(art, size: 60),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium,
                    ),
                  ],
                ),
              ),
            ),
            ),
          ),
      ],
    );
  }
}

/// Lime invitation to the official workshops.
class _ServiceBanner extends StatelessWidget {
  const _ServiceBanner();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: NineSpringTap(
        onTap: () => _pushRoute(context, RouteNames.garage),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: AppColors.primary,
            borderRadius: AppRadius.dialogRadius,
          ),
          child: Stack(
            children: [
              Positioned(
                right: -40,
                top: -30,
                bottom: -30,
                width: 190,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.textInverse.withValues(alpha: 0.22),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Waktunya Servis?',
                            style: AppTextStyles.h3.copyWith(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Pilih bengkel resmi dan jam yang pas untukmu.',
                            style: AppTextStyles.bodyCompact.copyWith(color: AppColors.ink),
                          ),
                          const SizedBox(height: 12),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: AppColors.ink,
                              borderRadius: AppRadius.pillRadius,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              child: Text(
                                'Atur Jadwal',
                                style: AppTextStyles.labelMedium
                                    .copyWith(color: AppColors.textInverse),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    const NineArtImage(NineArt.car, size: 96),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityRow extends StatelessWidget {
  final HomeActivityItemEntity activity;

  const _ActivityRow({required this.activity});

  @override
  Widget build(BuildContext context) {
    final (art, route, tone) = switch (activity.type) {
      HomeActivityType.mallOrder => (NineArt.truck, RouteNames.orderHistory, AppColors.infoText),
      HomeActivityType.garageBooking => (NineArt.booking, RouteNames.garage, AppColors.limeText),
      HomeActivityType.eWarranty => (
          NineArt.warranty,
          RouteNames.eWarranty,
          AppColors.warningText,
        ),
    };
    return InkWell(
      onTap: () => _pushRoute(context, route),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NineArtTile(art),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(activity.title, style: AppTextStyles.labelLarge),
                  const SizedBox(height: 2),
                  Text(
                    activity.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyCompact,
                  ),
                  const SizedBox(height: 8),
                  NineTinyPill(
                    activity.statusLabel,
                    background: tone.withValues(alpha: 0.1),
                    foreground: tone,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            const Icon(TablerIcons.chevron_right, size: 16, color: AppColors.textMuted),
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
            'Produk Terbaik',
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
