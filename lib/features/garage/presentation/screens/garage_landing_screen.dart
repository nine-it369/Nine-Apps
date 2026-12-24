import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../shared/widgets/media/nine_art.dart';
import '../../../../core/router/route_names.dart';
import '../../../auth/domain/entities/whatsapp_verification.dart';
import '../../../auth/presentation/widgets/auth_feedback.dart';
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
import '../../../../shared/widgets/layout/section_title.dart';
import '../../../../shared/widgets/controls/filter_pill.dart';
import '../../../../shared/widgets/layout/light_status_bar.dart';
import '../../../../shared/widgets/layout/centered_message.dart';
import '../../../../shared/widgets/controls/header_icon_button.dart';
import '../../../../shared/widgets/layout/message_card.dart';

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
              persist: false,
              action: SnackBarAction(
                label: 'Coba Lagi',
                onPressed: () =>
                    context.read<GarageLandingBloc>().add(const LoadGarageLandingEvent()),
              ),
            ),
          ),
        builder: (context, state) => Column(
          children: [
            LightStatusBar(
              child: NinePatternHeader(
                title: 'Booking',
                subtitle: 'Reservasi & Instalasi Resmi Nine',
                pattern: NinePatternKind.circuitTrace,
                leading: NineBackButton.glass(onPressed: () => _close(context)),
                actions: [
                  HeaderIconButton(
                    icon: TablerIcons.history,
                    tooltip: 'Riwayat Booking & SPK',
                    onTap: () => _push(context, RouteNames.garageSpk),
                  ),
                  const SizedBox(width: 8),
                  HeaderIconButton(
                    icon: TablerIcons.plus,
                    tooltip: 'Buat Booking Baru',
                    onTap: () => _push(context, RouteNames.booking),
                  ),
                ],
              ),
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
      return CenteredMessage(
        child: NineMessageCard.error(
          title: 'Layanan Bengkel Belum Tersedia',
          message: state.errorMessage ?? 'Gagal memuat data cabang bengkel.',
          onRetry: reload,
        ),
      );
    }

    void book([BookingArgs? args]) => _push(context, RouteNames.booking, args);
    void bookVariant(VariantEntity v) => book(BookingArgs(variantId: v.id));
    final booking = state.activeBookings.firstOrNull;

    final sections = <Widget>[
      _BookingPortalCard(
        onStartBooking: () => book(),
        onCheckTicket: () => _push(context, RouteNames.ticketLookup),
        onHistory: () => _push(context, RouteNames.garageSpk),
      ),
      if (state.packages.isNotEmpty)
        _PackagesSection(packages: state.packages, onBook: book),
      if (booking != null)
        Column(
          children: [
            SectionTitle(
              'Booking Kamu',
              action: 'Riwayat',
              onAction: () => _push(context, RouteNames.garageSpk),
            ),
            BookingSummaryCard(booking: booking),
          ],
        )
      else if (state.bookingsRequireLogin)
        _LoginCard(
          onLogin: () async {
            final bloc = context.read<GarageLandingBloc>();
            await openAuthScreen(context, channel: AuthChannel.garage);
            if (!bloc.isClosed) bloc.add(const LoadGarageLandingEvent());
          },
        ),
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
        separatorBuilder: (_, _) => const SizedBox(height: 24),
        itemBuilder: (_, i) => sections[i],
      ),
    );
  }
}

class _BookingPortalCard extends StatelessWidget {
  final VoidCallback onStartBooking;
  final VoidCallback onCheckTicket;
  final VoidCallback onHistory;

  const _BookingPortalCard({
    required this.onStartBooking,
    required this.onCheckTicket,
    required this.onHistory,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.obsidian,
        borderRadius: AppRadius.dialogRadius,
        border: Border.all(
          color: AppColors.textInverse.withValues(alpha: 0.12),
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/service_obsidian_hero.jpg',
              fit: BoxFit.cover,
              alignment: Alignment.centerRight,
              errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.obsidian),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  stops: const [0.0, 0.62, 1.0],
                  colors: [
                    AppColors.obsidian,
                    AppColors.obsidian.withValues(alpha: 0.92),
                    AppColors.obsidian.withValues(alpha: 0.35),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Booking Servis & Instalasi',
                  style: AppTextStyles.h3.copyWith(
                    color: AppColors.textInverse,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pilih kendaraan, layanan bengkel resmi, dan slot jadwal dalam 5 langkah.',
                  style: AppTextStyles.bodyCompact.copyWith(
                    color: AppColors.textInverse.withValues(alpha: 0.72),
                  ),
                ),
                const SizedBox(height: 16),
                NinePillButton(
                  label: 'Mulai Booking Baru',
                  trailing: TablerIcons.arrow_right,
                  onDark: true,
                  onPressed: onStartBooking,
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: NinePillButton(
                        label: 'Cek SPK',
                        leading: TablerIcons.search,
                        secondary: true,
                        onDark: true,
                        height: 42,
                        onPressed: onCheckTicket,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: NinePillButton(
                        label: 'Riwayat',
                        leading: TablerIcons.history,
                        secondary: true,
                        onDark: true,
                        height: 42,
                        onPressed: onHistory,
                      ),
                    ),
                  ],
                ),
              ],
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
        SectionTitle(
          'Pilihan Paket Bengkel',
          subtitle: 'Suku cadang & jasa instalasi bergaransi resmi',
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
              ClipRRect(
                borderRadius: AppRadius.squircleRadius,
                child: SizedBox(
                  width: 68,
                  height: 68,
                  child: NineNetworkImage.directus(
                    package.thumbnailId,
                    width: 72,
                    fit: BoxFit.cover,
                    placeholderIcon: TablerIcons.tool,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    NineTinyPill('${package.estimatedMinutes(false)} MENIT'),
                    const SizedBox(height: 6),
                    Text(
                      package.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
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
              NinePillButton(
                compact: true,
                label: 'Booking',
                height: 38,
                onPressed: onBook,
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
          style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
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
          const NineArtTile(NineArt.password),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Masuk untuk melihat booking & E-SPK Anda.',
              style: AppTextStyles.labelMedium,
            ),
          ),
          const SizedBox(width: 8),
          NinePillButton(
            compact: true,
            label: 'Masuk',
            height: 38,
            onPressed: onLogin,
          ),
        ],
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
        const SectionTitle('Member Baru? Ini Promomu!',
          subtitle: 'Voucher jasa instalasi & suku cadang resmi',
        ),
        SizedBox(
          height: _ProductCard.heightFor(context),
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
    return Container(
      width: 172,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: AppRadius.squircleRadius,
        color: AppColors.primary,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const NineArtImage(NineArt.voucher, size: 24),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Voucher Servis',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.tabularXs.copyWith(color: AppColors.ink),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            voucher.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.ink),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _amount,
              style: AppTextStyles.tabularLarge.copyWith(
                fontSize: 20,
                color: AppColors.ink,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.textInverse.withValues(alpha: 0.45),
              borderRadius: AppRadius.smRadius,
            ),
            child: Text(
              voucher.code,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.mono.copyWith(fontSize: 11, color: AppColors.ink),
            ),
          ),
          if (voucher.minPurchase > 0) ...[
            const SizedBox(height: 4),
            Text(
              'Min. ${CurrencyFormatter.format(voucher.minPurchase)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.caption.copyWith(color: AppColors.ink),
            ),
          ],
          const Spacer(),
          Material(
            color: AppColors.ink,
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
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(TablerIcons.copy, size: 14, color: AppColors.textInverse),
                    const SizedBox(width: 8),
                    Text(
                      'Salin',
                      style: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textInverse,
                      ),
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
        const SectionTitle('Cabang Bengkel Resmi'),
        BentoCard(
          child: Column(
            children: [
              for (final (i, ws) in workshops.indexed) ...[
                if (i > 0) const Divider(height: 22, color: AppColors.borderSubtle),
                Row(
                  children: [
                    const NineArtTile(NineArt.address, size: 40),
                    const SizedBox(width: 12),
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
        const SectionTitle('Lagi Disuka di Bengkel Nine',
          subtitle: 'Suku cadang resmi, bisa langsung dipasang di bengkel',
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterPill(
                label: 'Semua',
                selected: state.selectedCategoryId == null,
                onTap: () => _select(null),
              ),
              for (final c in state.categories)
                if (used.contains(c.id)) ...[
                  const SizedBox(width: 8),
                  FilterPill(
                    label: c.name,
                    selected: state.selectedCategoryId == c.id,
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
                mainAxisExtent: _ProductCard.heightFor(context, imageHeight: 128, showStock: true),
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

  /// Card height for the text size of the device.
  static double heightFor(
    BuildContext context, {
    double imageHeight = 104,
    bool showStock = false,
  }) =>
      imageHeight + 26 + MediaQuery.textScalerOf(context).scale(showStock ? 96 : 78);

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
                    child: NineNetworkImage.directus(
                      variant.thumbnailId ?? variant.images.firstOrNull,
                      width: 200,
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
              padding: const EdgeInsets.all(12),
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
                              .copyWith(fontWeight: FontWeight.w700, height: 1.3),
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
          const NineArtTile(NineArt.care),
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
          NinePillButton(
            compact: true,
            label: 'Tanya',
            height: 38,
            leading: TablerIcons.brand_whatsapp,
            onPressed: () => unawaited(
              WhatsappLauncher.openCare(
                context,
                message: 'Halo Nine Garage, saya ingin tanya estimasi biaya servis.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
