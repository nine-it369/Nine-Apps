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
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/utils/whatsapp_launcher.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../../shared/widgets/media/nine_network_image.dart';
import '../../domain/entities/package_entity.dart';
import '../../domain/entities/variant_entity.dart';
import '../../domain/entities/voucher_entity.dart';
import '../../domain/entities/workshop_entity.dart';
import '../blocs/garage_landing_bloc.dart';
import '../blocs/garage_landing_event.dart';
import '../blocs/garage_landing_state.dart';
import '../booking_args.dart';
import '../widgets/booking_summary_card.dart';
import '../widgets/garage_filter_pill.dart';

/// SCR-05: Garage landing (`screen-garage-landing` in the prototype).
///
/// The prototype's flash sale is left out: the garage backend has no such data.
class GarageLandingScreen extends StatelessWidget {
  const GarageLandingScreen({super.key});

  static void _close(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      unawaited(Navigator.of(context).maybePop());
    }
  }

  static void _push(BuildContext context, String route, [Object? extra]) {
    unawaited(HapticFeedback.lightImpact());
    unawaited(GoRouter.maybeOf(context)?.push(route, extra: extra));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surface,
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
        builder: (context, state) => Column(
          children: [
            NinePatternHeader(
              title: 'Booking',
              subtitle: 'Layanan Reservasi & Instalasi Resmi Nine',
              pattern: NinePatternKind.circuitTrace,
              leading: NineBackButton.glass(onPressed: () => _close(context)),
              actions: [
                _HeaderAction(
                  icon: TablerIcons.history,
                  tooltip: 'Riwayat Booking & SPK',
                  onTap: () => _push(context, RouteNames.garageSpk),
                ),
                const SizedBox(width: 8),
                _HeaderAction(
                  icon: TablerIcons.plus,
                  tooltip: 'Buat Booking Baru',
                  onTap: () => _push(context, RouteNames.booking),
                ),
              ],
            ),
            Expanded(child: _buildBody(context, state)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, GarageLandingState state) {
    void reload() => context.read<GarageLandingBloc>().add(const LoadGarageLandingEvent());

    if (state.status == GarageLandingStatus.loading) {
      return const NineScreenLoading(message: 'Memuat layanan bengkel resmi...');
    }
    if (state.status == GarageLandingStatus.error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: NineErrorState(
            title: 'Layanan Bengkel Belum Tersedia',
            message: state.errorMessage ?? 'Gagal memuat data cabang bengkel.',
            onRetry: reload,
          ),
        ),
      );
    }

    void book([BookingArgs? args]) => _push(context, RouteNames.booking, args);
    void bookVariant(VariantEntity v) => book(BookingArgs(variantId: v.id));
    final booking = state.activeBookings.firstOrNull;

    final sections = <Widget>[
      if (state.packages.isNotEmpty)
        _PackagesSection(packages: state.packages, onBook: book),
      if (booking != null)
        Column(
          children: [
            _SectionHeader(
              title: 'Booking Kamu',
              action: 'Riwayat',
              onAction: () => _push(context, RouteNames.garageSpk),
            ),
            BookingSummaryCard(booking: booking, showVehicle: true),
          ],
        )
      else if (state.bookingsRequireLogin)
        _LoginCard(onLogin: () => _push(context, RouteNames.login)),
      _PromoBanner(onTap: book),
      if (state.vouchers.isNotEmpty)
        _VouchersSection(
          vouchers: state.vouchers,
          variants: state.variants,
          onTapVariant: bookVariant,
        ),
      if (state.workshops.isNotEmpty) _WorkshopsSection(workshops: state.workshops),
      if (state.variants.isNotEmpty)
        _CatalogSection(state: state, onTapVariant: bookVariant),
      const _AdvisorCard(),
    ];

    return RefreshIndicator(
      color: AppColors.primaryDark,
      onRefresh: () async => reload(),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        itemCount: sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: 22),
        itemBuilder: (_, i) => sections[i],
      ),
    );
  }
}

class _HeaderAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _HeaderAction({required this.icon, required this.tooltip, required this.onTap});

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
            color: AppColors.textInverse.withValues(alpha: 0.12),
            borderRadius: AppRadius.squircleRadius,
            border: Border.all(color: AppColors.textInverse.withValues(alpha: 0.16)),
          ),
          child: Icon(icon, size: 20, color: AppColors.textInverse),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? badge;
  final String? action;
  final VoidCallback? onAction;

  const _SectionHeader({
    required this.title,
    this.subtitle,
    this.badge,
    this.action,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, right: 2, bottom: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      title.toUpperCase(),
                      style: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                      ),
                    ),
                    ?badge,
                  ],
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle!,
                    style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          if (action != null)
            InkWell(
              onTap: onAction,
              borderRadius: AppRadius.smRadius,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 0, 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      action!,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(TablerIcons.chevron_right, size: 13, color: AppColors.ink),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PackagesSection extends StatelessWidget {
  final List<PackageEntity> packages;
  final void Function([BookingArgs? args]) onBook;

  const _PackagesSection({required this.packages, required this.onBook});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _SectionHeader(
          title: 'Pilihan Paket Bengkel',
          subtitle: 'Paket lengkap suku cadang + jasa instalasi & garansi resmi',
          badge: const NineTinyPill('JASA + PART', background: AppColors.primary),
          action: 'Lihat Semua',
          onAction: onBook,
        ),
        for (final (i, p) in packages.take(4).indexed) ...[
          if (i > 0) const SizedBox(height: 12),
          _PackageCard(package: p, onBook: () => onBook(BookingArgs(packageId: p.id))),
        ],
      ],
    );
  }
}

class _PackageCard extends StatelessWidget {
  final PackageEntity package;
  final VoidCallback onBook;

  const _PackageCard({required this.package, required this.onBook});

  @override
  Widget build(BuildContext context) {
    final price = package.effectivePrice(false);
    final original = package.originalPrice(false);
    return BentoCard(
      onTap: onBook,
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 72,
                height: 72,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.squircleRadius,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: NineDirectusImage(package.thumbnailId),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        NineTinyPill('${package.estimatedMinutes(false)} MENIT'),
                        const NineTinyPill.green('CABANG RESMI'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      package.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w800),
                    ),
                    if (package.description.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        package.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:
                            AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 22, color: AppColors.borderSubtle),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Biaya Jasa & Part Lengkap',
                      style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 2),
                    _PriceLine(price: price, original: original),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 94,
                child: NinePillButton(label: 'Booking', height: 38, onPressed: onBook),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PriceLine extends StatelessWidget {
  final num price;
  final num original;

  const _PriceLine({required this.price, required this.original});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(
          CurrencyFormatter.format(price),
          style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w800),
        ),
        if (original > price)
          Text(
            CurrencyFormatter.format(original),
            style: AppTextStyles.caption.copyWith(
              color: AppColors.textSecondary,
              decoration: TextDecoration.lineThrough,
            ),
          ),
      ],
    );
  }
}

/// Booking history needs an account.
class _LoginCard extends StatelessWidget {
  final VoidCallback onLogin;

  const _LoginCard({required this.onLogin});

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      child: Row(
        children: [
          const Icon(TablerIcons.lock, size: 20, color: AppColors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Masuk untuk melihat booking & E-SPK Anda.',
              style: AppTextStyles.labelMedium,
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 84,
            child: NinePillButton(label: 'Masuk', height: 38, onPressed: onLogin),
          ),
        ],
      ),
    );
  }
}

class _PromoBanner extends StatelessWidget {
  final VoidCallback onTap;

  const _PromoBanner({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Promo instalasi BiLED di bengkel resmi',
      child: NineSpringTap(
        onTap: onTap,
        child: ClipRRect(
          borderRadius: AppRadius.squircleRadius,
          child: Image.asset(
            'assets/images/nine_promo_biled.jpg',
            height: 128,
            width: double.infinity,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}

class _VouchersSection extends StatelessWidget {
  final List<VoucherEntity> vouchers;
  final List<VariantEntity> variants;
  final ValueChanged<VariantEntity> onTapVariant;

  const _VouchersSection({
    required this.vouchers,
    required this.variants,
    required this.onTapVariant,
  });

  @override
  Widget build(BuildContext context) {
    final discounted = variants.where((v) => v.nowPrice < v.price && v.isInStock).take(8);
    return Column(
      children: [
        const _SectionHeader(
          title: 'Member Baru? Ini Promomu!',
          subtitle: 'Voucher jasa instalasi & suku cadang resmi',
        ),
        SizedBox(
          height: 208,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final voucher in vouchers) ...[
                _VoucherCard(voucher: voucher),
                const SizedBox(width: 12),
              ],
              for (final v in discounted) ...[
                SizedBox(
                  width: 140,
                  child: _ProductCard(variant: v, onTap: () => onTapVariant(v)),
                ),
                const SizedBox(width: 12),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _VoucherCard extends StatelessWidget {
  final VoucherEntity voucher;

  const _VoucherCard({required this.voucher});

  String get _amount {
    final value = voucher.discountCar > voucher.discountMotorcycle
        ? voucher.discountCar
        : voucher.discountMotorcycle;
    if (value <= 0) return voucher.name;
    return voucher.discountType == 'percentage' ? '$value%' : CurrencyFormatter.format(value);
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.textInverse.withValues(alpha: 0.7);
    return Container(
      width: 172,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: AppRadius.squircleRadius,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2B3D1F), Color(0xFF1E2820), Color(0xFF121F15)],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(TablerIcons.ticket, size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'VOUCHER SERVIS',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.tabularXs.copyWith(color: AppColors.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            voucher.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(color: muted),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _amount,
              style: AppTextStyles.tabularLarge.copyWith(
                fontSize: 20,
                color: AppColors.textInverse,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.textInverse.withValues(alpha: 0.1),
              borderRadius: AppRadius.smRadius,
              border: Border.all(color: AppColors.textInverse.withValues(alpha: 0.15)),
            ),
            child: Text(
              voucher.code,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.mono.copyWith(fontSize: 10, color: AppColors.textInverse),
            ),
          ),
          if (voucher.minPurchase > 0) ...[
            const SizedBox(height: 4),
            Text(
              'Min. ${CurrencyFormatter.format(voucher.minPurchase)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: muted),
            ),
          ],
          const Spacer(),
          Material(
            color: AppColors.primary,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                unawaited(HapticFeedback.lightImpact());
                unawaited(Clipboard.setData(ClipboardData(text: voucher.code)));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Kode voucher ${voucher.code} disalin')),
                );
              },
              child: SizedBox(
                height: 36,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(TablerIcons.copy, size: 14, color: AppColors.ink),
                    const SizedBox(width: 6),
                    Text(
                      'Salin',
                      style:
                          AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w800),
                    ),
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

class _WorkshopsSection extends StatelessWidget {
  final List<WorkshopEntity> workshops;

  const _WorkshopsSection({required this.workshops});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _SectionHeader(title: 'Cabang Bengkel Resmi'),
        BentoCard(
          child: Column(
            children: [
              for (final (i, ws) in workshops.indexed) ...[
                if (i > 0) const Divider(height: 22, color: AppColors.borderSubtle),
                Row(
                  children: [
                    const Icon(TablerIcons.map_pin, size: 17, color: AppColors.limeText),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ws.name,
                            style: AppTextStyles.labelMedium
                                .copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            ws.address,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall
                                .copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _CatalogSection extends StatefulWidget {
  final GarageLandingState state;
  final ValueChanged<VariantEntity> onTapVariant;

  const _CatalogSection({required this.state, required this.onTapVariant});

  @override
  State<_CatalogSection> createState() => _CatalogSectionState();
}

class _CatalogSectionState extends State<_CatalogSection> {
  static const _pageSize = 8;
  int _visible = _pageSize;

  void _select(int? id) {
    unawaited(HapticFeedback.lightImpact());
    setState(() => _visible = _pageSize);
    context.read<GarageLandingBloc>().add(SelectGarageCategoryEvent(id));
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final variants = state.filteredVariants;
    // Only categories that have products here, so no pill leads to an empty grid.
    final used = {for (final v in state.variants) v.categoryId};
    final items = variants.take(_visible).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionHeader(
          title: 'Lagi Disuka di Bengkel Nine',
          subtitle: 'Suku cadang resmi, bisa langsung dipasang di bengkel',
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              GarageFilterPill(
                label: 'Semua',
                isSelected: state.selectedCategoryId == null,
                onTap: () => _select(null),
              ),
              for (final c in state.categories)
                if (used.contains(c.id)) ...[
                  const SizedBox(width: 6),
                  GarageFilterPill(
                    label: c.name,
                    isSelected: state.selectedCategoryId == c.id,
                    onTap: () => _select(c.id),
                  ),
                ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, box) {
            final columns = box.maxWidth > 600 ? 4 : 2;
            return GridView.builder(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: items.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                mainAxisExtent: 236,
              ),
              itemBuilder: (_, i) => _ProductCard(
                variant: items[i],
                imageHeight: 128,
                showStock: true,
                onTap: () => widget.onTapVariant(items[i]),
              ),
            );
          },
        ),
        if (variants.length > _visible) ...[
          const SizedBox(height: 12),
          NinePillButton(
            label: 'Tampilkan Lebih Banyak',
            secondary: true,
            height: 44,
            onPressed: () => setState(() => _visible += _pageSize),
          ),
        ],
      ],
    );
  }
}

class _ProductCard extends StatelessWidget {
  final VariantEntity variant;
  final double imageHeight;
  final bool showStock;
  final VoidCallback onTap;

  const _ProductCard({
    required this.variant,
    required this.onTap,
    this.imageHeight = 104,
    this.showStock = false,
  });

  @override
  Widget build(BuildContext context) {
    final price = variant.nowPrice;
    final discounted = price < variant.price;
    final inStock = variant.isInStock;
    return BentoCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: imageHeight,
            decoration: const BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: NineDirectusImage(
                      variant.thumbnailId ?? variant.images.firstOrNull,
                    ),
                  ),
                ),
                if (discounted)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: NineTinyPill(
                      '-${((variant.price - price) / variant.price * 100).round()}%',
                      background: AppColors.danger,
                      foreground: AppColors.textInverse,
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    variant.displayName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      height: 1.3,
                    ),
                  ),
                  if (showStock) ...[
                    const SizedBox(height: 2),
                    Text(
                      inStock ? 'Stok Tersedia' : 'Stok Habis',
                      style: AppTextStyles.caption.copyWith(
                        fontWeight: FontWeight.w700,
                        color: inStock ? AppColors.limeText : AppColors.dangerText,
                      ),
                    ),
                  ],
                  const Spacer(),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          CurrencyFormatter.format(price),
                          style: AppTextStyles.labelMedium
                              .copyWith(fontWeight: FontWeight.w800, height: 1.3),
                        ),
                        if (discounted)
                          Text(
                            CurrencyFormatter.format(variant.price),
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondary,
                              decoration: TextDecoration.lineThrough,
                              height: 1.3,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdvisorCard extends StatelessWidget {
  const _AdvisorCard();

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.successBg,
              borderRadius: AppRadius.mdRadius,
            ),
            child: const Icon(TablerIcons.shield_check, size: 22, color: AppColors.limeText),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Tanya Estimasi Biaya Servis',
                  style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                ),
                Text(
                  'Konsultasi langsung dengan Service Advisor Nine',
                  style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 92,
            child: NinePillButton(
              label: 'Tanya',
              height: 38,
              leading: TablerIcons.brand_whatsapp,
              leadingColor: AppColors.primary,
              onPressed: () => unawaited(
                WhatsappLauncher.openCare(
                  context,
                  message: 'Halo Nine Garage, saya ingin tanya estimasi biaya servis.',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
