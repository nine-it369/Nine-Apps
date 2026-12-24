import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/mall_entities.dart';
import '../blocs/mall_bloc.dart';
import '../blocs/mall_catalog_cubit.dart';
import '../blocs/mall_event.dart';
import '../blocs/mall_state.dart';
import '../../../../shared/widgets/layout/section_title.dart';
import '../../../../shared/widgets/controls/filter_pill.dart';
import '../../../../shared/widgets/media/nine_network_image.dart';
import 'mall_shared_widgets.dart';
import 'mall_video_player.dart';

/// Official store banners; the bundled one stands in while there are none.
class MallBannerCarousel extends StatelessWidget {
  final List<MallCarouselEntity> banners;

  const MallBannerCarousel({super.key, required this.banners});

  @override
  Widget build(BuildContext context) {
    final urls = banners.isEmpty
        ? const ['assets/mall/banner_nine_autoseries.png']
        : [for (final banner in banners) banner.imageUrl];
    Widget slide(String url) => Semantics(
          image: true,
          label: 'Banner Nine AutoSeries Official Store',
          child: ClipRRect(
            borderRadius: AppRadius.cardRadius,
            child: ColoredBox(
              color: AppColors.headerCarbon,
              child: NineNetworkImage(url, width: MediaQuery.sizeOf(context).width),
            ),
          ),
        );
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = (constraints.maxWidth / 3).clamp(118.0, 260.0);
        if (urls.length == 1) return SizedBox(height: height, child: slide(urls.single));
        return NineCarousel(
          height: height,
          autoPlay: true,
          showArrows: true,
          items: [for (final url in urls) slide(url)],
        );
      },
    );
  }
}

/// "Lacak Pengiriman": one airway bill field with its button.
class MallAwbTracker extends StatefulWidget {
  const MallAwbTracker({super.key});

  @override
  State<MallAwbTracker> createState() => _MallAwbTrackerState();
}

class _MallAwbTrackerState extends State<MallAwbTracker> {
  String _awb = '';

  void _track() {
    FocusScope.of(context).unfocus();
    context.read<MallBloc>().add(TrackMallShipmentEvent(_awb));
  }

  @override
  Widget build(BuildContext context) {
    final isTracking = context.select<MallBloc, bool>((b) => b.state.isTrackingShipment);
    return BentoCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(TablerIcons.truck_delivery, size: 16, color: AppColors.ink),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Lacak Pengiriman Pesanan',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: NineFormField(
                  value: _awb,
                  hint: 'Masukkan nomor resi',
                  semanticLabel: 'Nomor resi pengiriman',
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.search,
                  onChanged: (value) => _awb = value,
                  onSubmitted: (_) => _track(),
                ),
              ),
              const SizedBox(width: 8),
              NinePillButton(
                compact: true,
                label: 'Lacak',
                height: 44,
                isLoading: isTracking,
                onPressed: _track,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "JELAJAHI PRODUK KAMI": parent category cards, sub category tabs, four products.
class MallExploreSection extends StatefulWidget {
  final ValueChanged<MallProductEntity> onOpen;
  final ValueChanged<MallCategoryEntity> onSeeAll;

  const MallExploreSection({super.key, required this.onOpen, required this.onSeeAll});

  @override
  State<MallExploreSection> createState() => _MallExploreSectionState();
}

class _MallExploreSectionState extends State<MallExploreSection> {
  late final MallBloc _mall = context.read<MallBloc>();
  late final _products = MallCatalogCubit(_mall.getCatalogUseCase);
  late MallCategoryEntity _parent = _mall.state.categories.first;
  MallCategoryEntity? _child;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    unawaited(_products.close());
    super.dispose();
  }

  void _load() => unawaited(
        _products.load(
          MallCatalogQuery(
            categoryIds: (_child ?? _parent).queryIds,
            warehouseId: _mall.state.selectedWarehouse?.id,
            limit: 4,
          ),
        ),
      );

  void _select(MallCategoryEntity parent, [MallCategoryEntity? child]) {
    if (parent.id == _parent.id && child?.id == _child?.id) return;
    setState(() {
      _parent = parent;
      _child = child;
    });
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final parents = _mall.state.categories;
    return BlocListener<MallBloc, MallState>(
      listenWhen: (a, b) => a.selectedWarehouse?.id != b.selectedWarehouse?.id,
      listener: (_, _) => _load(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            'JELAJAHI PRODUK KAMI',
            onAction: () => widget.onSeeAll(_child ?? _parent),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final parent in parents) ...[
                    if (parent != parents.first) const SizedBox(width: 12),
                    _CategoryCard(
                      category: parent,
                      selected: parent.id == _parent.id,
                      onTap: () => _select(parent),
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (_parent.children.length > 1) ...[
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: const BoxDecoration(
                border: Border(bottom: BorderSide(color: AppColors.borderSubtle)),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _SubcategoryTab(
                      label: 'Semua',
                      selected: _child == null,
                      onTap: () => _select(_parent),
                    ),
                    for (final child in _parent.children)
                      _SubcategoryTab(
                        label: child.name,
                        selected: _child?.id == child.id,
                        onTap: () => _select(_parent, child),
                      ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          BlocBuilder<MallCatalogCubit, MallCatalogState>(
            bloc: _products,
            builder: (context, state) => switch (state.status) {
              MallCatalogStatus.idle ||
              MallCatalogStatus.loading =>
                const MallProductGridSkeleton(count: 2),
              MallCatalogStatus.error => MallMessageCard(
                  icon: TablerIcons.cloud_off,
                  title: 'Produk Belum Bisa Dimuat',
                  message: state.errorMessage ?? 'Periksa koneksi Anda lalu coba lagi.',
                  onAction: _load,
                ),
              MallCatalogStatus.loaded when state.items.isEmpty => const MallMessageCard(
                  icon: TablerIcons.package_off,
                  title: 'Belum Ada Produk',
                  message: 'Produk kategori ini segera hadir.',
                ),
              MallCatalogStatus.loaded => MallProductGrid(
                  products: state.items,
                  onOpen: widget.onOpen,
                ),
            },
          ),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final MallCategoryEntity category;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryCard({required this.category, required this.selected, required this.onTap});

  IconData get _icon {
    final slug = category.slug.toLowerCase();
    if (slug.contains('shooting')) return TablerIcons.target;
    if (slug.contains('head') || slug.contains('biled')) return TablerIcons.bolt;
    if (slug.contains('light')) return TablerIcons.arrows_exchange;
    if (slug.contains('electric')) return TablerIcons.cpu;
    if (slug.contains('interior')) return TablerIcons.armchair;
    return TablerIcons.category;
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: SizedBox(
        width: 92,
        child: BentoCard(
          padding: const EdgeInsets.all(12),
          borderColor: selected ? AppColors.primary : null,
          borderWidth: selected ? 2 : 1,
          onTap: onTap,
          child: Column(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.surfaceStudio,
                  borderRadius: AppRadius.mdRadius,
                ),
                child: Icon(_icon, size: 20, color: AppColors.ink),
              ),
              const SizedBox(height: 8),
              Text(
                category.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: AppTextStyles.labelSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.ink : AppColors.textSecondary,
                  height: 1.25,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SubcategoryTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SubcategoryTab({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.only(right: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  width: 2,
                  color: selected ? AppColors.primary : Colors.transparent,
                ),
              ),
            ),
            child: Text(
              label,
              style: AppTextStyles.labelMedium.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected ? AppColors.ink : AppColors.textSecondary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MallProductSection extends StatelessWidget {
  final String title;
  final List<MallProductEntity> products;
  final ValueChanged<MallProductEntity> onOpen;
  final VoidCallback onSeeAll;

  const MallProductSection({
    super.key,
    required this.title,
    required this.products,
    required this.onOpen,
    required this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(title, onAction: onSeeAll),
          const SizedBox(height: 8),
          MallProductGrid(products: products, onOpen: onOpen),
        ],
      );
}

/// Ticket row: dark stub with the amount, terms on the right.
class MallVoucherSection extends StatelessWidget {
  final List<MallVoucherEntity> vouchers;

  const MallVoucherSection({super.key, required this.vouchers});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('VOUCHER BELANJA'),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          clipBehavior: Clip.none,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final voucher in vouchers) ...[
                  if (voucher != vouchers.first) const SizedBox(width: 12),
                  _VoucherTicket(voucher: voucher),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _VoucherTicket extends StatelessWidget {
  final MallVoucherEntity voucher;

  const _VoucherTicket({required this.voucher});

  void _copy(BuildContext context) {
    unawaited(Clipboard.setData(ClipboardData(text: voucher.code)));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('Kode ${voucher.code} disalin. Pakai di halaman checkout.')),
      );
  }

  void _showTerms(BuildContext context) {
    final until = voucher.validUntil;
    unawaited(
      NineBottomSheet.show<void>(
        context: context,
        title: voucher.title,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (voucher.subtitle.isNotEmpty) ...[
              Text(voucher.subtitle, style: AppTextStyles.bodyCompact),
              const SizedBox(height: 12),
            ],
            NineKeyValueTable(
              rows: [
                NineKeyValueRowData(label: 'Kode', value: voucher.code),
                NineKeyValueRowData(
                  label: 'Potongan',
                  value: '${voucher.discountLabel} ${voucher.discountUnit}',
                ),
                if (voucher.maxDiscount > 0)
                  NineKeyValueRowData(
                    label: 'Maksimal Potongan',
                    value: formatMallRupiah(voucher.maxDiscount),
                  ),
                if (voucher.minPurchase > 0)
                  NineKeyValueRowData(
                    label: 'Minimal Belanja',
                    value: formatMallRupiah(voucher.minPurchase),
                  ),
                if (until != null)
                  NineKeyValueRowData(label: 'Berlaku Sampai', value: DateTimeUtils.dayAndDate(until)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppTextStyles.caption.copyWith(color: AppColors.textSecondary);
    return SizedBox(
      width: 268,
      child: BentoCard(
        padding: EdgeInsets.zero,
        onTap: () => _copy(context),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 76,
              color: AppColors.ink,
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    child: Text(
                      voucher.discountLabel,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textInverse,
                      ),
                    ),
                  ),
                  Text(
                    voucher.discountUnit,
                    style: AppTextStyles.microHeader.copyWith(color: AppColors.brandLightGrey),
                  ),
                ],
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 4, 2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            voucher.code,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        NineTinyPill(voucher.badgeLabel, foreground: AppColors.textSecondary),
                        const SizedBox(width: 8),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      voucher.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: muted,
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            voucher.minPurchase > 0
                                ? 'Min. ${formatMallRupiah(voucher.minPurchase)}'
                                : 'Tanpa minimal belanja',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: muted,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _showTerms(context),
                          icon: const Icon(
                            TablerIcons.info_circle,
                            size: 14,
                            color: AppColors.textMuted,
                          ),
                          label: Text(
                            'Info',
                            style: AppTextStyles.labelSmall.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Entry to the workshop booking, over a photo of the Daan Mogot branch.
class MallGarageBanner extends StatelessWidget {
  final VoidCallback onTap;

  const MallGarageBanner({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final soft = AppTextStyles.caption.copyWith(
      color: AppColors.textInverse.withValues(alpha: 0.8),
    );
    return Semantics(
      button: true,
      child: Material(
        clipBehavior: Clip.antiAlias,
        borderRadius: AppRadius.cardRadius,
        color: AppColors.headerCarbon,
        child: Ink.image(
          image: const AssetImage('assets/images/nine-garage-daan-mogot.webp'),
          fit: BoxFit.cover,
          child: InkWell(
            onTap: onTap,
            child: Container(
              constraints: const BoxConstraints(minHeight: 144),
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xF2000000), Color(0xBF000000), Color(0x33000000)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const NineTinyPill(
                        'INSTALASI & SERVIS',
                        background: AppColors.primary,
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(TablerIcons.shield_check, size: 12, color: AppColors.primary),
                          const SizedBox(width: 4),
                          Text('Garansi Nasional', style: soft),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Booking Teknisi & Bengkel Resmi',
                    style: AppTextStyles.tabularMedium.copyWith(color: AppColors.textInverse),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Retrofit BiLED, Foglamp, Kelistrikan & Perawatan Berkala',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: soft.copyWith(fontSize: 11),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Pilih Bengkel & Jadwal',
                          style: AppTextStyles.tabularSmall.copyWith(color: AppColors.primary),
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(TablerIcons.arrow_right, size: 13, color: AppColors.primary),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MallVideoSection extends StatelessWidget {
  final List<MallVideoEntity> videos;

  const MallVideoSection({super.key, required this.videos});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('GALERI VIDEO PRODUK'),
        const SizedBox(height: 12),
        _FeaturedVideo(video: videos.first),
        for (final video in videos.skip(1).take(3)) ...[
          const SizedBox(height: 12),
          _VideoRow(video: video),
        ],
      ],
    );
  }
}

class _PlayBadge extends StatelessWidget {
  final double size;

  const _PlayBadge({this.size = 32});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
        child: Icon(TablerIcons.player_play_filled, size: size * 0.42, color: AppColors.textInverse),
      );
}

class _FeaturedVideo extends StatelessWidget {
  final MallVideoEntity video;

  const _FeaturedVideo({required this.video});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Putar video ${video.title}',
      child: ClipRRect(
        borderRadius: AppRadius.cardRadius,
        child: AspectRatio(
          aspectRatio: 16 / 10,
          child: GestureDetector(
            onTap: () => unawaited(showMallVideo(context, video)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                NineNetworkImage(mallVideoPoster(video), width: MediaQuery.sizeOf(context).width),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Color(0xE6000000), Color(0x40000000), Color(0x33000000)],
                    ),
                  ),
                ),
                const Center(child: _PlayBadge(size: 48)),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.tabularMedium.copyWith(color: AppColors.textInverse),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        video.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textInverse.withValues(alpha: 0.85),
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
    );
  }
}

class _VideoRow extends StatelessWidget {
  final MallVideoEntity video;

  const _VideoRow({required this.video});

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.all(12),
      onTap: () => unawaited(showMallVideo(context, video)),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: AppRadius.mdRadius,
            child: SizedBox(
              width: 112,
              height: 80,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  NineNetworkImage(mallVideoPoster(video), width: MediaQuery.sizeOf(context).width),
                  const ColoredBox(color: Color(0x40000000)),
                  const Center(child: _PlayBadge()),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  video.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  video.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      'Tonton',
                      style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(width: 4),
                    const Icon(TablerIcons.arrow_right, size: 13, color: AppColors.ink),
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

/// Horizontal list of product cards that bleeds to the screen edges.
class _ProductRail extends StatelessWidget {
  static const _width = 156.0;

  final int count;
  final MallProductGridCard Function(int index) card;

  const _ProductRail({required this.count, required this.card});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: _width + MallProductGridCard.textHeight(context),
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: count,
          separatorBuilder: (_, _) => const SizedBox(width: 12),
          itemBuilder: (_, i) => SizedBox(width: _width, child: card(i)),
        ),
      );
}

/// Only shown for flash sale items sent by the backend, with their real end time.
class MallFlashSaleSection extends StatelessWidget {
  final List<MallProductEntity> products;
  final ValueChanged<MallProductEntity> onOpen;
  final VoidCallback onExpired;

  const MallFlashSaleSection({
    super.key,
    required this.products,
    required this.onOpen,
    required this.onExpired,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final ends = [
      for (final product in products)
        if (product.flashSaleEndsAt?.isAfter(now) ?? false) product.flashSaleEndsAt!,
    ]..sort();
    return ColoredBox(
      color: AppColors.headerCarbon,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(TablerIcons.bolt, size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'FLASH SALE NINE MALL',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textInverse,
                      ),
                    ),
                  ),
                  if (ends.isNotEmpty)
                    NineCountdownTimer(
                      key: ValueKey(ends.first),
                      duration: ends.first.difference(now),
                      showHours: true,
                      backgroundColor: AppColors.danger,
                      foregroundColor: AppColors.textInverse,
                      onExpired: onExpired,
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _ProductRail(
              count: products.length,
              card: (i) => MallProductGridCard(
                product: products[i],
                onTap: () => onOpen(products[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MallHighlightSection extends StatelessWidget {
  final List<MallHighlightEntity> highlights;
  final ValueChanged<MallProductEntity> onOpen;

  const MallHighlightSection({super.key, required this.highlights, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: SectionTitle('PILIHAN NINE'),
        ),
        const SizedBox(height: 12),
        _ProductRail(
          count: highlights.length,
          card: (i) => MallProductGridCard(
            product: highlights[i].product,
            eyebrow: highlights[i].badgeLabel,
            title: highlights[i].title,
            onTap: () => onOpen(highlights[i].product),
          ),
        ),
      ],
    );
  }
}

class MallConsultBanner extends StatelessWidget {
  final VoidCallback onTap;

  const MallConsultBanner({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => _InfoBanner(
        icon: TablerIcons.brand_whatsapp,
        title: 'Bingung Pilih Produk?',
        message: 'Tanya tim Nine soal kecocokan produk dengan kendaraan Anda',
        action: 'Tanya',
        onTap: onTap,
      );
}

class MallAssuranceBanner extends StatelessWidget {
  final VoidCallback onTap;

  const MallAssuranceBanner({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) => _InfoBanner(
        icon: TablerIcons.shield_check,
        title: '100% Produk Original Nine AutoSeries',
        message: 'Garansi Resmi Nasional 1–2 Tahun & Bisa Pasang di Bengkel Resmi',
        action: 'Bengkel',
        onTap: onTap,
      );
}

class _InfoBanner extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String action;
  final VoidCallback onTap;

  const _InfoBanner({
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      backgroundColor: AppColors.surfaceMuted,
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.2),
              borderRadius: AppRadius.squircleRadius,
            ),
            child: Icon(icon, size: 24, color: AppColors.limeText),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilterPill(label: action, selected: true, onTap: onTap),
        ],
      ),
    );
  }
}

/// Products of a [MallCatalogCubit] with loading, empty, error and "more" states.
class MallCatalogSliver extends StatelessWidget {
  final MallCatalogCubit cubit;
  final ValueChanged<MallProductEntity> onOpen;
  final String emptyTitle;
  final String emptyMessage;

  const MallCatalogSliver({
    super.key,
    required this.cubit,
    required this.onOpen,
    this.emptyTitle = 'Produk Tidak Ditemukan',
    this.emptyMessage = 'Coba kata kunci lain atau pilih kategori berbeda.',
  });

  Widget _message(Widget child) => SliverToBoxAdapter(
        child: Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 0), child: child),
      );

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MallCatalogCubit, MallCatalogState>(
      bloc: cubit,
      builder: (context, state) {
        if (state.status == MallCatalogStatus.error) {
          return _message(
            MallMessageCard(
              icon: TablerIcons.cloud_off,
              title: 'Produk Belum Bisa Dimuat',
              message: state.errorMessage ?? 'Periksa koneksi Anda lalu coba lagi.',
              onAction: () => unawaited(cubit.reload()),
            ),
          );
        }
        if (state.status != MallCatalogStatus.loaded) {
          return _message(const MallProductGridSkeleton());
        }
        if (state.items.isEmpty) {
          return _message(
            MallMessageCard(
              icon: TablerIcons.package_off,
              title: emptyTitle,
              message: emptyMessage,
            ),
          );
        }
        return SliverMainAxisGroup(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              sliver: SliverLayoutBuilder(
                builder: (context, constraints) => SliverGrid.builder(
                  itemCount: state.items.length,
                  gridDelegate: mallProductGridDelegate(context, constraints.crossAxisExtent),
                  itemBuilder: (_, i) => MallProductGridCard(
                    key: ValueKey(state.items[i].id),
                    product: state.items[i],
                    onTap: () => onOpen(state.items[i]),
                  ),
                ),
              ),
            ),
            if (state.hasMore)
              _message(
                NinePillButton(
                  label: state.errorMessage != null ? 'Coba Muat Lagi' : 'Tampilkan Lebih Banyak',
                  secondary: true,
                  height: 44,
                  isLoading: state.isLoadingMore,
                  onPressed: () => unawaited(cubit.loadMore()),
                ),
              ),
          ],
        );
      },
    );
  }
}
