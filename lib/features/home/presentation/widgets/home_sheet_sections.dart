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
import '../../../mall/domain/entities/mall_entities.dart';
import '../../../mall/presentation/blocs/mall_bloc.dart';
import '../../../mall/presentation/blocs/mall_state.dart';
import '../../../profile/presentation/blocs/profile_bloc.dart';
import '../../../profile/presentation/blocs/profile_state.dart';
import '../../domain/entities/home_cockpit_entity.dart';
import '../utils/home_formatters.dart';
import 'home_leaderboard_teaser_card.dart';

/// Curved bottom sheet content for V1 Home Cockpit (`#FAFAFB` canvas).
class HomeSheetSections extends StatelessWidget {
  final HomeCockpitSummaryEntity summary;

  const HomeSheetSections({super.key, required this.summary});

  @override
  Widget build(BuildContext context) {
    final activeVehicle = summary.activeVehicle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _GreetingHeaderRow(
          odometerKm: activeVehicle?.odometerKm ?? 0,
          pointsBalance: summary.pointsBalance,
          cartItemCount: summary.cartItemCount,
        ),
        const SizedBox(height: AppSpacing.space3),
        NineSearchTrigger(
          placeholder: 'Cari produk, bengkel, GPS, LED...',
          roundedPill: false,
          onTap: () => _pushRoute(context, RouteNames.homeSearch),
        ),
        const SizedBox(height: AppSpacing.space5),
        _QuickServicesSection(context: context),
        const SizedBox(height: AppSpacing.space6),
        _ActivitiesSection(activities: summary.activities),
        const SizedBox(height: AppSpacing.space6),
        NineSectionHeader(
          title: 'Leaderboard',
          actionLabel: 'Buka Klasemen',
          onActionTap: () => _pushRoute(context, RouteNames.driveClubLeaderboard),
        ),
        const SizedBox(height: AppSpacing.space3),
        HomeLeaderboardTeaserCard(
          teaser: summary.leaderboardTeaser,
          onTap: () => _pushRoute(context, RouteNames.driveClubLeaderboard),
        ),
        const SizedBox(height: AppSpacing.space6),
        NinePromoBannerCard(
          eyebrow: 'Promo Bulan Ini',
          title: 'Diskon S/D 40% BiLED & Foglamp',
          subtitle: 'Termasuk Jasa Instalasi & Garansi 24 Bulan',
          trailing: const Icon(
            TablerIcons.chevron_right,
            color: AppColors.textInverse,
            size: 20,
          ),
          onTap: () => _goRoute(context, RouteNames.mall),
        ),
        const SizedBox(height: AppSpacing.space6),
        const _BestProductsSection(),
        const SizedBox(height: AppSpacing.dockBottomBuffer),
      ],
    );
  }
}

class _GreetingHeaderRow extends StatelessWidget {
  final int odometerKm;
  final int pointsBalance;
  final int cartItemCount;

  const _GreetingHeaderRow({
    required this.odometerKm,
    required this.pointsBalance,
    required this.cartItemCount,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BlocBuilder<ProfileBloc, ProfileState>(
                builder: (context, profileState) {
                  final name = profileState.user.name.isNotEmpty
                      ? profileState.user.name
                      : 'Sobat Nine';
                  return Text(
                    'Hai, $name',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.h3.copyWith(fontSize: 17),
                  );
                },
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: AppSpacing.space3,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  NineSpringTap(
                    onTap: () => _pushRoute(context, RouteNames.loyalty),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          TablerIcons.coin,
                          size: 14,
                          color: AppColors.gold,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          HomeFormatters.formatPoints(pointsBalance),
                          style: AppTextStyles.labelMedium.copyWith(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        TablerIcons.gauge,
                        size: 14,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        HomeFormatters.formatKm(odometerKm),
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.space2),
        _CartActionButton(
          itemCount: cartItemCount,
          onTap: () => _pushRoute(context, RouteNames.mallCart),
        ),
      ],
    );
  }
}

class _CartActionButton extends StatelessWidget {
  final int itemCount;
  final VoidCallback onTap;

  const _CartActionButton({required this.itemCount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Keranjang Belanja',
      child: NineSpringTap(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.obsidian,
                borderRadius: AppRadius.squircleRadius,
              ),
              child: const Icon(
                TablerIcons.shopping_cart,
                size: 20,
                color: AppColors.textInverse,
              ),
            ),
            if (itemCount > 0)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: AppRadius.pillRadius,
                  ),
                  child: Text(
                    '$itemCount',
                    style: AppTextStyles.mono.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: AppColors.obsidian,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickServicesSection extends StatelessWidget {
  final BuildContext context;

  const _QuickServicesSection({required this.context});

  @override
  Widget build(BuildContext _) {
    return NineQuickServiceGrid(
      items: [
        NineQuickServiceItem(
          id: 'mall',
          label: 'Belanja Suku Cadang',
          icon: TablerIcons.shopping_bag,
          badge: 'Ori',
          onTap: () => _goRoute(context, RouteNames.mall),
        ),
        NineQuickServiceItem(
          id: 'garage',
          label: 'Booking Bengkel',
          icon: TablerIcons.tool,
          tone: NineTone.info,
          badge: 'SPK',
          onTap: () => _pushRoute(context, RouteNames.garage),
        ),
        NineQuickServiceItem(
          id: 'iot',
          label: 'Aksesoris IoT',
          icon: TablerIcons.devices,
          tone: NineTone.success,
          onTap: () => _goRoute(context, RouteNames.accessories),
        ),
        NineQuickServiceItem(
          id: 'roadside',
          label: 'Bantuan Darurat',
          icon: TablerIcons.ambulance,
          tone: NineTone.danger,
          badge: '24/7',
          onTap: () {
            unawaited(HapticFeedback.lightImpact());
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Hotline Darurat Roadside: 021-5099-9999'),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _ActivitiesSection extends StatelessWidget {
  final List<HomeActivityItemEntity> activities;

  const _ActivitiesSection({required this.activities});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NineSectionHeader(
          title: 'Aktifitas',
          actionLabel: 'Lihat Semua',
          onActionTap: () => _pushRoute(context, RouteNames.orderHistory),
        ),
        const SizedBox(height: AppSpacing.space3),
        ...activities.map((item) {
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space2),
            child: NineActivityTile(
              icon: _activityIcon(item.type),
              title: item.title,
              subtitle: item.subtitle,
              statusTag: FittedBox(
                fit: BoxFit.scaleDown,
                child: NineStatusPill(
                  label: item.statusLabel,
                  tone: _activityTone(item.type),
                  surface: NineStatusSurface.soft,
                  borderless: true,
                ),
              ),
              onTap: () => _handleActivityTap(context, item.type),
            ),
          );
        }),
      ],
    );
  }

  IconData _activityIcon(HomeActivityType type) => switch (type) {
        HomeActivityType.mallOrder => TablerIcons.truck_delivery,
        HomeActivityType.garageBooking => TablerIcons.calendar_check,
        HomeActivityType.eWarranty => TablerIcons.shield_check,
      };

  NineTone _activityTone(HomeActivityType type) => switch (type) {
        HomeActivityType.mallOrder => NineTone.info,
        HomeActivityType.garageBooking => NineTone.green,
        HomeActivityType.eWarranty => NineTone.success,
      };

  void _handleActivityTap(BuildContext context, HomeActivityType type) {
    switch (type) {
      case HomeActivityType.mallOrder:
        _pushRoute(context, RouteNames.orderHistory);
      case HomeActivityType.garageBooking:
        _pushRoute(context, RouteNames.ticketLookup);
      case HomeActivityType.eWarranty:
        _goRoute(context, RouteNames.profile);
    }
  }
}

class _BestProductsSection extends StatelessWidget {
  const _BestProductsSection();

  /// Shows only real Mall catalog items; hides itself when the catalog is
  /// empty or failed, so no fabricated prices/ratings reach the customer.
  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MallBloc, MallState>(
      buildWhen: (previous, current) => previous.products != current.products,
      builder: (context, mallState) {
        final products = mallState.products.take(2).toList();
        if (products.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NineSectionHeader(
              title: 'Produk Terbaik',
              actionLabel: 'Lihat Semua',
              onActionTap: () => _goRoute(context, RouteNames.mall),
            ),
            const SizedBox(height: AppSpacing.space3),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var i = 0; i < 2; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.space3),
                  Expanded(
                    child: i < products.length
                        ? _BestProductCard(product: products[i])
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ],
        );
      },
    );
  }
}

class _BestProductCard extends StatelessWidget {
  final MallProductEntity product;

  const _BestProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final hasDiscount = product.discPrice > 0 && product.discPrice < product.price;
    final imageUrl = product.imageUrl;
    const placeholder = Center(
      child: Icon(TablerIcons.bolt, size: 32, color: AppColors.textMuted),
    );
    return NineProductCard(
      title: product.name,
      price: hasDiscount ? product.discPrice : product.price,
      originalPrice: hasDiscount ? product.price : null,
      discountBadgeText: hasDiscount
          ? '-${((product.price - product.discPrice) / product.price * 100).round()}%'
          : null,
      media: imageUrl == null || imageUrl.isEmpty
          ? placeholder
          : Image.network(
              imageUrl,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => placeholder,
            ),
      onTap: () => _goRoute(context, RouteNames.mall),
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
