import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/mall_entities.dart';
import '../blocs/mall_bloc.dart';
import '../blocs/mall_event.dart';
import '../blocs/mall_state.dart';
import '../widgets/mall_shared_widgets.dart';

/// SCR-10: Master Mall Landing Screen (`screen-mall-landing`).
class MallLandingScreen extends StatefulWidget {
  const MallLandingScreen({super.key});

  @override
  State<MallLandingScreen> createState() => _MallLandingScreenState();
}

class _MallLandingScreenState extends State<MallLandingScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _awbController = TextEditingController();
  bool _heroVideoPlaying = false;
  bool _heroVideoMuted = true;

  static const List<MallVideoEntity> _bundledShowcaseVideos = [
    MallVideoEntity(
      id: 1,
      title: 'OPTIMUS TPE Carpet',
      description:
          'Cetakan presisi per tipe mobil, tahan air, dan mudah dibersihkan.',
      posterUrl: 'assets/mall/poster_karpet.webp',
      videoUrl: 'assets/videos/karpet.mp4',
    ),
    MallVideoEntity(
      id: 2,
      title: 'LUXIMOS Biled Projector',
      description:
          'Cahaya fokus dengan cut-off presisi tanpa menyilaukan lawan arah.',
      posterUrl: 'assets/mall/poster_biled.webp',
      videoUrl: 'assets/videos/luximos_biled_projector.mp4',
    ),
    MallVideoEntity(
      id: 3,
      title: 'LUXIMOS Shooting Light',
      description:
          'Sorotan jarak jauh material full die-cast tahan segala cuaca.',
      posterUrl: 'assets/mall/poster_tembak.webp',
      videoUrl: 'assets/videos/luximos_lampu_tembak_sorot.mp4',
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    _awbController.dispose();
    super.dispose();
  }

  void _openProductDetail(BuildContext context, MallProductEntity product) {
    unawaited(
      context.push(
        RouteNames.mallProductDetailPath(product.id),
        extra: product,
      ),
    );
  }

  void _openCategory(
    BuildContext context, {
    required int categoryId,
    required String title,
  }) {
    unawaited(
      context.push(
        RouteNames.mallCategoryPath(categoryId),
        extra: title,
      ),
    );
  }

  void _showVideoPreviewSheet(BuildContext context, MallVideoEntity video) {
    unawaited(
      NineBottomSheet.show<void>(
        context: context,
        title: video.title,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            NineVideoHeroCard(
              videoChild: MallProductImage(imageUrl: video.posterUrl),
              title: video.title,
              subtitle: 'Official Showcase Nine AutoSeries',
              isPlaying: true,
              isMuted: _heroVideoMuted,
              onToggleMute: () =>
                  setState(() => _heroVideoMuted = !_heroVideoMuted),
            ),
            const SizedBox(height: AppSpacing.space3),
            Text(video.description, style: AppTextStyles.bodyCompact),
          ],
        ),
      ),
    );
  }

  void _showShipmentResult(
    BuildContext context,
    MallShipmentTrackingEntity tracking,
  ) {
    unawaited(
      NineBottomSheet.show<void>(
        context: context,
        title: 'Status Pengiriman',
        child: NineKeyValueTable(
          rows: [
            NineKeyValueRowData(label: 'Nomor Resi', value: tracking.awbNumber),
            NineKeyValueRowData(label: 'Ekspedisi', value: tracking.courier),
            NineKeyValueRowData(
              label: 'Status',
              value: tracking.status,
              valueTone: NineTone.green,
            ),
            NineKeyValueRowData(
              label: 'Lokasi Terakhir',
              value: tracking.lastLocation,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MallBloc, MallState>(
      listenWhen: (prev, curr) =>
          prev.shipmentTracking != curr.shipmentTracking ||
          prev.trackingError != curr.trackingError,
      listener: (context, state) {
        if (state.shipmentTracking != null) {
          _showShipmentResult(context, state.shipmentTracking!);
        } else if (state.trackingError != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.trackingError!)),
          );
        }
      },
      builder: (context, mallState) {
        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              context.read<MallBloc>().add(const InitMallEvent());
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: AppSpacing.dockBottomBuffer),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context, mallState),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.screenGutter,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: AppSpacing.space3),
                        if (mallState.warehouses.isNotEmpty) ...[
                          _buildWarehouseSelector(context, mallState),
                          const SizedBox(height: AppSpacing.space3),
                        ],
                        _buildAwbTracker(context, mallState),
                        const SizedBox(height: AppSpacing.sectionGap),
                        if (mallState.searchQuery.trim().isNotEmpty ||
                            mallState.selectedCategoryId != null) ...[
                          _buildFilteredCatalog(context, mallState),
                        ] else ...[
                          _buildHeroCarousel(context, mallState),
                          const SizedBox(height: AppSpacing.sectionGap),
                          _buildExploreSection(context, mallState),
                          if (mallState.flashSaleProducts.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.sectionGap),
                            _buildFlashSaleSection(context, mallState),
                          ],
                          if (mallState.vouchers.isNotEmpty) ...[
                            const SizedBox(height: AppSpacing.sectionGap),
                            _buildVoucherSection(context, mallState),
                          ],
                          const SizedBox(height: AppSpacing.sectionGap),
                          _buildGaragePartnerBanner(context),
                          const SizedBox(height: AppSpacing.sectionGap),
                          _buildVideoGallery(context, mallState),
                          if (mallState.products.length > 2) ...[
                            const SizedBox(height: AppSpacing.sectionGap),
                            _buildBestSellerSection(context, mallState),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, MallState mallState) {
    final categories = mallState.categories;

    return NinePatternHeader(
      title: 'Nine Mall Official Store',
      subtitle: '100% Suku Cadang Resmi & Garansi Nasional',
      actions: [
        Semantics(
          button: true,
          label: 'Riwayat Pesanan Mall',
          child: NineSpringTap(
            onTap: () => unawaited(context.push(RouteNames.orderHistory)),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.textInverse.withValues(alpha: 0.12),
                borderRadius: AppRadius.mdRadius,
                border: Border.all(
                  color: AppColors.textInverse.withValues(alpha: 0.16),
                ),
              ),
              child: const Icon(
                TablerIcons.history,
                color: AppColors.textInverse,
                size: 19,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.space2),
        MallHeaderCartButton(
          count: mallState.cartTotalQuantity,
          onDark: true,
          onTap: () => unawaited(context.push(RouteNames.mallCart)),
        ),
      ],
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppRadius.mdRadius,
            ),
            child: Row(
              children: [
                const Icon(
                  TablerIcons.search,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
                const SizedBox(width: AppSpacing.space2),
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: AppTextStyles.bodyCompact.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    onChanged: (q) => context
                        .read<MallBloc>()
                        .add(SearchMallProductEvent(q)),
                    decoration: InputDecoration(
                      hintText: 'Cari BiLED, foglamp, klakson...',
                      hintStyle: AppTextStyles.bodyCompact.copyWith(
                        color: AppColors.textMuted,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
                if (mallState.searchQuery.isNotEmpty)
                  NineSpringTap(
                    onTap: () {
                      _searchController.clear();
                      context
                          .read<MallBloc>()
                          .add(const SearchMallProductEvent(''));
                    },
                    child: const Icon(
                      TablerIcons.x,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (categories.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.space2),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _CategoryPill(
                    label: 'Semua',
                    selected: mallState.selectedCategoryId == null,
                    onTap: () => context
                        .read<MallBloc>()
                        .add(const FilterMallCategoryEvent(null)),
                  ),
                  for (final cat in categories)
                    _CategoryPill(
                      label: cat.name,
                      selected: mallState.selectedCategoryId == cat.id,
                      onTap: () => context
                          .read<MallBloc>()
                          .add(FilterMallCategoryEvent(cat.id)),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWarehouseSelector(BuildContext context, MallState mallState) {
    final active = mallState.selectedWarehouse ?? mallState.warehouses.first;
    return NineWarehouseBar(
      warehouseName: active.name,
      distanceText: active.distanceText ??
          (active.city.isNotEmpty ? active.city : 'Gudang Resmi Nine'),
      stockCount: mallState.activeWarehouseReadyProductCount,
      onTap: () => unawaited(
        showMallWarehousePickerSheet(
          context: context,
          warehouses: mallState.warehouses,
          selectedWarehouse: active,
          onSelected: (wh) =>
              context.read<MallBloc>().add(SelectMallWarehouseEvent(wh)),
        ),
      ),
    );
  }

  Widget _buildAwbTracker(BuildContext context, MallState mallState) {
    return NineCard(
      padding: NineCardPadding.sm,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                TablerIcons.truck,
                size: 16,
                color: AppColors.textPrimary,
              ),
              const SizedBox(width: AppSpacing.space2),
              Expanded(
                child: Text(
                  'Lacak Pengiriman Pesanan (AWB)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space2),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.space3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: AppRadius.smRadius,
                    border: Border.all(color: AppColors.border),
                  ),
                  alignment: Alignment.center,
                  child: TextField(
                    controller: _awbController,
                    style: AppTextStyles.mono.copyWith(
                      color: AppColors.textPrimary,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Masukkan nomor resi ekspedisi...',
                      hintStyle: AppTextStyles.bodySmall,
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              NineButton(
                text: 'Lacak Resi',
                size: NineSize.sm,
                loading: mallState.isTrackingShipment,
                onPressed: () => context
                    .read<MallBloc>()
                    .add(TrackMallShipmentEvent(_awbController.text)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCarousel(BuildContext context, MallState mallState) {
    if (mallState.carousels.isNotEmpty) {
      return NineCarousel(
        height: 156,
        autoPlay: mallState.carousels.length > 1,
        showArrows: mallState.carousels.length > 1,
        items: mallState.carousels
            .map(
              (banner) => ClipRRect(
                borderRadius: AppRadius.cardRadius,
                child: MallProductImage(imageUrl: banner.imageUrl),
              ),
            )
            .toList(),
      );
    }

    return ClipRRect(
      borderRadius: AppRadius.cardRadius,
      child: AspectRatio(
        aspectRatio: 16 / 8,
        child: Stack(
          fit: StackFit.expand,
          children: [
            const MallProductImage(
              imageUrl: 'assets/mall/banner_nine_autoseries.png',
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    AppColors.obsidian.withValues(alpha: 0.8),
                    AppColors.obsidian.withValues(alpha: 0.1),
                  ],
                ),
              ),
            ),
            Positioned(
              left: AppSpacing.space4,
              right: AppSpacing.space4,
              bottom: AppSpacing.space4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'NINE AUTOSERIES OFFICIAL STORE',
                    style: AppTextStyles.microHeader.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space1),
                  Text(
                    'Katalog Suku Cadang Resmi 2026',
                    style: AppTextStyles.titleMedium.copyWith(
                      color: AppColors.textInverse,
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

  Widget _buildFilteredCatalog(BuildContext context, MallState mallState) {
    final results = mallState.filteredProducts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NineSectionHeader(
          title: 'HASIL KATALOG (${results.length})',
          actionLabel: 'Reset',
          onActionTap: () {
            _searchController.clear();
            context.read<MallBloc>()
              ..add(const SearchMallProductEvent(''))
              ..add(const FilterMallCategoryEvent(null));
          },
        ),
        const SizedBox(height: AppSpacing.space2),
        if (results.isEmpty)
          const NineEmptyState(
            title: 'Produk Tidak Ditemukan',
            description:
                'Coba gunakan kata kunci lain atau pilih kategori berbeda.',
            icon: NineIconBox(
              icon: Icon(TablerIcons.search_off),
              size: NineSize.xl,
            ),
          )
        else
          _buildTwoColumnGrid(context, mallState, results),
      ],
    );
  }

  Widget _buildExploreSection(BuildContext context, MallState mallState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NineSectionHeader(
          title: 'JELAJAHI PRODUK KAMI',
          actionLabel: 'Lihat Semua',
          onActionTap: () => _openCategory(
            context,
            categoryId: 0,
            title: 'Seluruh Produk Nine',
          ),
        ),
        const SizedBox(height: AppSpacing.space2),
        if (mallState.status == MallStatus.loading &&
            mallState.products.isEmpty)
          const NineScreenLoading(message: 'Memuat katalog Nine Mall...')
        else if (mallState.status == MallStatus.error &&
            mallState.products.isEmpty)
          NineErrorState(
            title: 'Katalog Belum Tersedia',
            message: mallState.errorMessage ??
                'Koneksi ke server Nine Mall sedang terganggu.',
            onRetry: () => context.read<MallBloc>().add(const InitMallEvent()),
          )
        else if (mallState.products.isEmpty)
          const NineEmptyState(
            title: 'Belum Ada Produk Tersedia',
            description:
                'Katalog produk resmi Nine Mall akan segera tampil di sini.',
            icon: NineIconBox(
              icon: Icon(TablerIcons.package_off),
              size: NineSize.xl,
            ),
          )
        else ...[
          if (mallState.categories.isNotEmpty) ...[
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: mallState.categories.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(width: AppSpacing.space2),
                itemBuilder: (context, idx) {
                  final cat = mallState.categories[idx];
                  return NineButton(
                    text: cat.name,
                    size: NineSize.sm,
                    variant: NineButtonVariant.secondary,
                    onPressed: () => _openCategory(
                      context,
                      categoryId: cat.id,
                      title: cat.name,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.space3),
          ],
          _buildTwoColumnGrid(
            context,
            mallState,
            mallState.products.take(4).toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildFlashSaleSection(BuildContext context, MallState mallState) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.space4),
      decoration: BoxDecoration(
        color: AppColors.headerCarbon,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space4,
            ),
            child: Row(
              children: [
                const Icon(
                  TablerIcons.bolt,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: AppSpacing.space1),
                Expanded(
                  child: Text(
                    'FLASH SALE NINE MALL',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelLarge.copyWith(
                      color: AppColors.textInverse,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.space2),
                const Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: NineCountdownTimer(
                      duration: Duration(hours: 2, minutes: 45),
                      showHours: true,
                      backgroundColor: AppColors.danger,
                      foregroundColor: AppColors.textInverse,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.space3),
          SizedBox(
            height: 248,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.space4,
              ),
              itemCount: mallState.flashSaleProducts.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(width: AppSpacing.space3),
              itemBuilder: (context, idx) {
                final product = mallState.flashSaleProducts[idx];
                return MallProductGridCard(
                  width: 158,
                  product: product,
                  activeWarehouseId: mallState.selectedWarehouse?.id,
                  warehouseName: mallState.selectedWarehouse?.name,
                  flashSaleAccent: true,
                  onTap: () => _openProductDetail(context, product),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherSection(BuildContext context, MallState mallState) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NineSectionHeader(title: 'VOUCHER BELANJA'),
        const SizedBox(height: AppSpacing.space2),
        SizedBox(
          height: 172,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: mallState.vouchers.length,
            separatorBuilder: (_, _) =>
                const SizedBox(width: AppSpacing.space3),
            itemBuilder: (context, index) {
              final voucher = mallState.vouchers[index];
              return SizedBox(
                width: 280,
                child: NineVoucherCard(
                  selectable: true,
                  voucher: NineVoucherItem(
                    id: voucher.code,
                    code: voucher.code,
                    title: voucher.title,
                    description: voucher.subtitle,
                    discountValue: voucher.discountLabel,
                    discountLabel: voucher.discountUnit,
                    scope: NineVoucherScope.mall,
                    scopeLabel: 'NINE MALL',
                    typeLabel: voucher.badgeLabel,
                    minPurchase: voucher.minPurchase > 0
                        ? 'Min. ${formatMallRupiah(voucher.minPurchase)}'
                        : null,
                    validUntil: 'Kode: ${voucher.code}',
                  ),
                  onSelect: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          'Kode voucher ${voucher.code} siap digunakan saat checkout.',
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildGaragePartnerBanner(BuildContext context) {
    return NinePromoBannerCard(
      height: 158,
      eyebrow: 'Instalasi & Servis • Nine Garage Mitra',
      title: 'Booking Teknisi & Bengkel Resmi',
      subtitle: 'Retrofit BiLED, Foglamp, Kelistrikan & Garansi Nasional',
      trailing: const Icon(
        TablerIcons.arrow_right,
        color: AppColors.primary,
        size: 20,
      ),
      onTap: () => unawaited(context.push(RouteNames.garage)),
    );
  }

  Widget _buildVideoGallery(BuildContext context, MallState mallState) {
    final videos =
        mallState.videos.isNotEmpty ? mallState.videos : _bundledShowcaseVideos;
    final featured = videos.first;
    final secondary = videos.skip(1).take(2).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NineSectionHeader(title: 'GALERI VIDEO PRODUK'),
        const SizedBox(height: AppSpacing.space2),
        NineVideoHeroCard(
          videoChild: MallProductImage(imageUrl: featured.posterUrl),
          title: featured.title,
          subtitle: featured.description,
          isPlaying: _heroVideoPlaying,
          isMuted: _heroVideoMuted,
          onTogglePlay: () {
            setState(() => _heroVideoPlaying = !_heroVideoPlaying);
            _showVideoPreviewSheet(context, featured);
          },
          onToggleMute: () =>
              setState(() => _heroVideoMuted = !_heroVideoMuted),
        ),
        for (final item in secondary) ...[
          const SizedBox(height: AppSpacing.space2),
          NineCard(
            interactive: true,
            padding: NineCardPadding.sm,
            onTap: () => _showVideoPreviewSheet(context, item),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: AppRadius.smRadius,
                  child: SizedBox(
                    width: 96,
                    height: 64,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        MallProductImage(imageUrl: item.posterUrl),
                        Center(
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: const BoxDecoration(
                              color: AppColors.obsidian,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              TablerIcons.player_play_filled,
                              color: AppColors.textInverse,
                              size: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelMedium,
                      ),
                      const SizedBox(height: AppSpacing.space1),
                      Text(
                        item.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBestSellerSection(BuildContext context, MallState mallState) {
    final bestSellers = mallState.products.skip(2).take(4).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NineSectionHeader(
          title: 'PRODUK TERBARU & TERLARIS',
          actionLabel: 'Lihat Semua',
          onActionTap: () => _openCategory(
            context,
            categoryId: 0,
            title: 'Produk Terlaris Nine',
          ),
        ),
        const SizedBox(height: AppSpacing.space2),
        _buildTwoColumnGrid(context, mallState, bestSellers),
      ],
    );
  }

  Widget _buildTwoColumnGrid(
    BuildContext context,
    MallState mallState,
    List<MallProductEntity> items,
  ) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: AppSpacing.space3,
        crossAxisSpacing: AppSpacing.space3,
        childAspectRatio: 0.68,
      ),
      itemBuilder: (context, idx) {
        final product = items[idx];
        return MallProductGridCard(
          product: product,
          activeWarehouseId: mallState.selectedWarehouse?.id,
          warehouseName: mallState.selectedWarehouse?.name,
          onTap: () => _openProductDetail(context, product),
        );
      },
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: AppSpacing.space2),
      child: NineSpringTap(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.space3,
            vertical: AppSpacing.space2,
          ),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primary
                : AppColors.textInverse.withValues(alpha: 0.14),
            borderRadius: AppRadius.pillRadius,
          ),
          child: Text(
            label,
            style: AppTextStyles.labelSmall.copyWith(
              color: selected ? AppColors.obsidian : AppColors.textInverse,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}
