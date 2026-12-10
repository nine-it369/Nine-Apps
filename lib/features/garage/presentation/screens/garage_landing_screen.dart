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
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/entities/booking_entity.dart';
import '../../domain/entities/garage_category_entity.dart';
import '../../domain/entities/package_entity.dart';
import '../../domain/entities/variant_entity.dart';
import '../../domain/entities/voucher_entity.dart';
import '../../domain/entities/workshop_entity.dart';
import '../blocs/garage_landing_bloc.dart';
import '../blocs/garage_landing_event.dart';
import '../blocs/garage_landing_state.dart';
import '../widgets/dialogs/booking_detail_modal.dart';
import '../widgets/garage_filter_pill.dart';

/// SCR-05: Nine Garage® Landing Screen (`screen-garage-landing`).
/// Built with Clean Architecture (`GarageLandingBloc`), `NinePatternHeader` (circuit),
/// and zero hardcoded colors or fake production fallbacks.
class GarageLandingScreen extends StatelessWidget {
  const GarageLandingScreen({super.key});

  void _closeScreen(BuildContext context) {
    unawaited(HapticFeedback.lightImpact());
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      unawaited(Navigator.of(context).maybePop());
    }
  }

  void _push(BuildContext context, String route) {
    unawaited(HapticFeedback.lightImpact());
    unawaited(GoRouter.maybeOf(context)?.push(route));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: BlocConsumer<GarageLandingBloc, GarageLandingState>(
        listenWhen: (previous, current) =>
            current.status == GarageLandingStatus.loaded &&
            current.errorMessage != null &&
            current.errorMessage != previous.errorMessage,
        listener: (context, state) => ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              action: SnackBarAction(
                label: 'Coba Lagi',
                onPressed: () =>
                    context.read<GarageLandingBloc>().add(const LoadGarageLandingEvent()),
              ),
            ),
          ),
        builder: (context, state) {
          return Column(
            children: [
              NinePatternHeader(
                title: 'Nine Garage®',
                subtitle: 'Instalasi Presisi & Servis Kendaraan',
                pattern: NinePatternKind.circuitTrace,
                leading: NineBackButton.glass(
                  onPressed: () => _closeScreen(context),
                ),
                actions: [
                  _HeaderIconAction(
                    icon: TablerIcons.history,
                    tooltip: 'Riwayat Booking & SPK',
                    onTap: () => _push(context, RouteNames.garageSpk),
                  ),
                  const SizedBox(width: AppSpacing.space2),
                  _HeaderIconAction(
                    icon: TablerIcons.plus,
                    tooltip: 'Buat Booking Baru',
                    onTap: () => _push(context, RouteNames.booking),
                  ),
                ],
              ),
              Expanded(
                child: _GarageLandingBody(
                  state: state,
                  onRetry: () => context
                      .read<GarageLandingBloc>()
                      .add(const LoadGarageLandingEvent()),
                  onBookNow: () => _push(context, RouteNames.booking),
                  onOpenSpkList: () => _push(context, RouteNames.garageSpk),
                  onLookupTicket: () => _push(context, RouteNames.ticketLookup),
                  onLogin: () => _push(context, RouteNames.login),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HeaderIconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderIconAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: NineSpringTap(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: AppColors.obsidianSurface,
            borderRadius: AppRadius.squircleRadius,
            border: Border.all(
              color: AppColors.textInverse.withValues(alpha: 0.16),
            ),
          ),
          child: Icon(icon, size: 20, color: AppColors.textInverse),
        ),
      ),
    );
  }
}

class _GarageLandingBody extends StatelessWidget {
  final GarageLandingState state;
  final VoidCallback onRetry;
  final VoidCallback onBookNow;
  final VoidCallback onOpenSpkList;
  final VoidCallback onLookupTicket;
  final VoidCallback onLogin;

  const _GarageLandingBody({
    required this.state,
    required this.onRetry,
    required this.onBookNow,
    required this.onOpenSpkList,
    required this.onLookupTicket,
    required this.onLogin,
  });

  @override
  Widget build(BuildContext context) {
    if (state.status == GarageLandingStatus.loading) {
      return const NineScreenLoading(message: 'Memuat layanan bengkel resmi...');
    }
    if (state.status == GarageLandingStatus.error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space6),
          child: NineErrorState(
            title: 'Layanan Bengkel Belum Tersedia',
            message: state.errorMessage ?? 'Gagal memuat data cabang bengkel.',
            onRetry: onRetry,
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.space4,
        AppSpacing.screenGutter,
        AppSpacing.space8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _GarageHeroCtaCard(
            onBookNow: onBookNow,
            onOpenSpkList: onOpenSpkList,
            onLookupTicket: onLookupTicket,
          ),
          if (state.bookingsRequireLogin) ...[
            const SizedBox(height: AppSpacing.space6),
            _LoginForBookingsCard(onLogin: onLogin),
          ] else if (state.activeBookings.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.space6),
            _ActiveBookingsSection(
              bookings: state.activeBookings,
              onOpenHistory: onOpenSpkList,
            ),
          ],
          if (state.packages.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.space6),
            _PackagesSection(packages: state.packages, onBookNow: onBookNow),
          ],
          if (state.vouchers.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.space6),
            _VouchersSection(vouchers: state.vouchers),
          ],
          if (state.workshops.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.space6),
            _WorkshopsSection(workshops: state.workshops, onBookNow: onBookNow),
          ],
          if (state.variants.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.space6),
            _PartsCatalogSection(
              categories: state.categories,
              selectedCategoryId: state.selectedCategoryId,
              variants: state.filteredVariants,
              onSelectCategory: (id) {
                unawaited(HapticFeedback.lightImpact());
                context.read<GarageLandingBloc>().add(SelectGarageCategoryEvent(id));
              },
              onBookNow: onBookNow,
            ),
          ],
        ],
      ),
    );
  }
}

class _GarageHeroCtaCard extends StatelessWidget {
  final VoidCallback onBookNow;
  final VoidCallback onOpenSpkList;
  final VoidCallback onLookupTicket;

  const _GarageHeroCtaCard({
    required this.onBookNow,
    required this.onOpenSpkList,
    required this.onLookupTicket,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.space5),
      decoration: BoxDecoration(
        color: AppColors.obsidian,
        borderRadius: AppRadius.heroRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: NineStatusPill(
                    label: 'Bengkel Resmi Buka',
                    surface: NineStatusSurface.darkFlat,
                    dot: true,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              Text(
                '09:00 – 18:00 WIB',
                style: AppTextStyles.tabularSmall.copyWith(
                  color: AppColors.textInverse.withValues(alpha: 0.78),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space3),
          Text(
            'Reservasi Pit & E-SPK Digital',
            style: AppTextStyles.h2.copyWith(color: AppColors.textInverse),
          ),
          const SizedBox(height: AppSpacing.space1),
          Text(
            'Pemasangan BiLED Projector, Dashcam 4K, Smart LED & kelistrikan bergaransi resmi.',
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textInverse.withValues(alpha: 0.78),
            ),
          ),
          const SizedBox(height: AppSpacing.space4),
          NineButton(
            text: 'Buat Reservasi Servis (Booking)',
            block: true,
            size: NineSize.lg,
            leadingIcon: const Icon(
              TablerIcons.calendar_plus,
              size: 18,
              color: AppColors.obsidian,
            ),
            onPressed: onBookNow,
          ),
          const SizedBox(height: AppSpacing.space3),
          Row(
            children: [
              Expanded(
                child: NineButton.obsidian(
                  text: 'Riwayat SPK',
                  size: NineSize.sm,
                  leadingIcon: const Icon(
                    TablerIcons.history,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  onPressed: onOpenSpkList,
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              Expanded(
                child: NineButton.obsidian(
                  text: 'Cek Tiket',
                  size: NineSize.sm,
                  leadingIcon: const Icon(
                    TablerIcons.qrcode,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  onPressed: onLookupTicket,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActiveBookingsSection extends StatelessWidget {
  final List<BookingEntity> bookings;
  final VoidCallback onOpenHistory;

  const _ActiveBookingsSection({
    required this.bookings,
    required this.onOpenHistory,
  });

  @override
  Widget build(BuildContext context) {
    final latest = bookings.first;
    final ticket = latest.bookingTicket ?? '';
    final status = latest.bookingStatus;
    final title = latest.workshopName?.isNotEmpty == true
        ? latest.workshopName!
        : 'Reservasi Nine Garage';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NineSectionHeader(
          title: 'Booking Kamu',
          actionLabel: 'Riwayat',
          onActionTap: onOpenHistory,
        ),
        const SizedBox(height: AppSpacing.space3),
        NineCard(
          interactive: true,
          onTap: () => unawaited(BookingDetailModal.show(context, latest)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '#$ticket',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.mono,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space2),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: NineStatusPill(
                      label: GarageStatusHelper.label(status),
                      tone: GarageStatusHelper.tone(status),
                      surface: NineStatusSurface.soft,
                      borderless: true,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.space2),
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelLarge,
              ),
              const SizedBox(height: 4),
              Text(
                '${latest.bookingDate} • ${latest.hour} WIB • ${latest.vehicleModel} (${latest.vehiclePlat})',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PackagesSection extends StatelessWidget {
  final List<PackageEntity> packages;
  final VoidCallback onBookNow;

  const _PackagesSection({required this.packages, required this.onBookNow});

  @override
  Widget build(BuildContext context) {
    final preview = packages.take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NineSectionHeader(
          title: 'Pilihan Paket Bengkel',
          actionLabel: 'Lihat Semua',
          onActionTap: onBookNow,
        ),
        const SizedBox(height: AppSpacing.space3),
        ...preview.map((pkg) {
          final hasDiscount = pkg.nowPrice > 0 && pkg.nowPrice < pkg.price;
          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space3),
            child: NinePackageBundleCard(
              title: pkg.name,
              description: pkg.description,
              durationText: pkg.benefits.isNotEmpty ? pkg.benefits.first : 'Cabang Resmi',
              price: hasDiscount ? pkg.nowPrice : pkg.price,
              originalPrice: hasDiscount ? pkg.price : null,
              badge: const FittedBox(
                fit: BoxFit.scaleDown,
                child: NineStatusPill(
                  label: 'Jasa + Part',
                  surface: NineStatusSurface.soft,
                  borderless: true,
                ),
              ),
              thumbnail: Image.asset(
                'assets/images/projector.webp',
                fit: BoxFit.contain,
                errorBuilder: (_, _, _) => const Center(
                  child: Icon(TablerIcons.tool, size: 28, color: AppColors.textMuted),
                ),
              ),
              onActionTap: onBookNow,
              onTap: onBookNow,
            ),
          );
        }),
      ],
    );
  }
}

class _VouchersSection extends StatelessWidget {
  final List<VoucherEntity> vouchers;

  const _VouchersSection({required this.vouchers});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NineSectionHeader(title: 'Voucher Servis Bengkel'),
        const SizedBox(height: AppSpacing.space3),
        SizedBox(
          height: 152,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: vouchers.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.space3),
            itemBuilder: (context, index) => _VoucherPromoTile(voucher: vouchers[index]),
          ),
        ),
      ],
    );
  }
}

class _VoucherPromoTile extends StatelessWidget {
  final VoucherEntity voucher;

  const _VoucherPromoTile({required this.voucher});

  @override
  Widget build(BuildContext context) {
    final maxDiscount = voucher.discountCar > voucher.discountMotorcycle
        ? voucher.discountCar
        : voucher.discountMotorcycle;

    return Container(
      width: 210,
      padding: const EdgeInsets.all(AppSpacing.space4),
      decoration: BoxDecoration(
        color: AppColors.obsidian,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(TablerIcons.ticket, size: 15, color: AppColors.primary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      voucher.code,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.tabularXs.copyWith(color: AppColors.primary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.space2),
              Text(
                voucher.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelLarge.copyWith(color: AppColors.textInverse),
              ),
              if (maxDiscount > 0) ...[
                const SizedBox(height: 2),
                Text(
                  'Hemat s/d ${CurrencyFormatter.format(maxDiscount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.tabularSmall.copyWith(
                    color: AppColors.textInverse.withValues(alpha: 0.78),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
          NineButton(
            text: 'Salin Kode',
            block: true,
            size: NineSize.sm,
            leadingIcon: const Icon(
              TablerIcons.copy,
              size: 14,
              color: AppColors.obsidian,
            ),
            onPressed: () {
              unawaited(HapticFeedback.lightImpact());
              unawaited(Clipboard.setData(ClipboardData(text: voucher.code)));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Kode voucher ${voucher.code} disalin')),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WorkshopsSection extends StatelessWidget {
  final List<WorkshopEntity> workshops;
  final VoidCallback onBookNow;

  const _WorkshopsSection({required this.workshops, required this.onBookNow});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NineSectionHeader(title: 'Cabang Bengkel Resmi'),
        const SizedBox(height: AppSpacing.space3),
        ...workshops.map(
          (ws) => Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.space3),
            child: NineCard(
              interactive: true,
              onTap: onBookNow,
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: AppRadius.squircleRadius,
                    ),
                    child: const Icon(
                      TablerIcons.building_store,
                      size: 22,
                      color: AppColors.obsidian,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                ws.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.titleMedium,
                              ),
                            ),
                            const SizedBox(width: AppSpacing.space2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: NineStatusPill(
                                label: ws.code,
                                tone: NineTone.info,
                                surface: NineStatusSurface.soft,
                                borderless: true,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ws.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PartsCatalogSection extends StatelessWidget {
  final List<GarageCategoryEntity> categories;
  final int? selectedCategoryId;
  final List<VariantEntity> variants;
  final ValueChanged<int?> onSelectCategory;
  final VoidCallback onBookNow;

  const _PartsCatalogSection({
    required this.categories,
    required this.selectedCategoryId,
    required this.variants,
    required this.onSelectCategory,
    required this.onBookNow,
  });

  @override
  Widget build(BuildContext context) {
    final visible = variants.take(6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NineSectionHeader(title: 'Suku Cadang & Pasang di Bengkel'),
        const SizedBox(height: AppSpacing.space3),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              GarageFilterPill(
                label: 'Semua',
                isSelected: selectedCategoryId == null,
                onTap: () => onSelectCategory(null),
              ),
              for (final category in categories) ...[
                const SizedBox(width: AppSpacing.space2),
                GarageFilterPill(
                  label: category.name,
                  isSelected: selectedCategoryId == category.id,
                  onTap: () => onSelectCategory(category.id),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.space3),
        if (visible.isEmpty)
          const NineEmptyState(
            icon: Icon(TablerIcons.package),
            title: 'Belum Ada Produk di Kategori Ini',
            description: 'Pilih kategori lain atau langsung buat booking bengkel.',
          )
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: visible.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: AppSpacing.space3,
              mainAxisSpacing: AppSpacing.space3,
              childAspectRatio: 0.78,
            ),
            itemBuilder: (context, index) {
              final v = visible[index];
              final hasDiscount = v.nowPrice > 0 && v.nowPrice < v.price;
              return NineProductCard(
                title: v.displayName,
                price: hasDiscount ? v.nowPrice : v.price,
                originalPrice: hasDiscount ? v.price : null,
                discountBadgeText: hasDiscount
                    ? '-${((v.price - v.nowPrice) / v.price * 100).round()}%'
                    : null,
                media: const Center(
                  child: Icon(TablerIcons.bolt, size: 32, color: AppColors.textMuted),
                ),
                onTap: onBookNow,
              );
            },
          ),
      ],
    );
  }
}

/// Booking history needs an account; shown instead of calling a 401 endpoint UI.
class _LoginForBookingsCard extends StatelessWidget {
  final VoidCallback onLogin;

  const _LoginForBookingsCard({required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return NineCard(
      child: Row(
        children: [
          const Icon(TablerIcons.lock, color: AppColors.textMuted),
          const SizedBox(width: AppSpacing.space3),
          Expanded(
            child: Text(
              'Masuk untuk melihat booking & E-SPK Anda.',
              style: AppTextStyles.bodyMedium,
            ),
          ),
          const SizedBox(width: AppSpacing.space2),
          NineButton.obsidian(text: 'Masuk', size: NineSize.sm, onPressed: onLogin),
        ],
      ),
    );
  }
}
