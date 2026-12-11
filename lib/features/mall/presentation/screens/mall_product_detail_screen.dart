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
import '../../domain/entities/mall_entities.dart';
import '../blocs/mall_bloc.dart';
import '../blocs/mall_event.dart';
import '../blocs/mall_product_detail_bloc.dart';
import '../blocs/mall_state.dart';
import '../widgets/mall_shared_widgets.dart';

/// SCR-10C: Mall Product Detail Page (`/mall/product/:id`).
class MallProductDetailScreen extends StatelessWidget {
  const MallProductDetailScreen({super.key});

  void _openFullscreenViewer(
    BuildContext context,
    List<String> images,
    int initialIndex,
  ) {
    if (images.isEmpty) return;
    unawaited(
      showDialog<void>(
        context: context,
        barrierColor: AppColors.obsidian,
        builder: (dialogCtx) {
          return Scaffold(
            backgroundColor: AppColors.obsidian,
            body: SafeArea(
              child: Stack(
                children: [
                  PageView.builder(
                    controller: PageController(initialPage: initialIndex),
                    itemCount: images.length,
                    itemBuilder: (_, idx) => InteractiveViewer(
                      minScale: 1,
                      maxScale: 4,
                      child: Center(
                        child: MallProductImage(
                          imageUrl: images[idx],
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: AppSpacing.space4,
                    right: AppSpacing.space4,
                    child: NineButton.smokedGlass(
                      iconOnly: true,
                      size: NineSize.sm,
                      rounded: NineRounded.pill,
                      icon: const Icon(TablerIcons.x, size: 18),
                      onPressed: () =>
                          unawaited(Navigator.of(dialogCtx).maybePop()),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _shareProduct(BuildContext context, MallProductEntity product) {
    final shareText =
        '${product.name} (${formatMallRupiah(product.effectivePrice)}) — Nine Mall Official Store';
    unawaited(Clipboard.setData(ClipboardData(text: shareText)));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Tautan & info produk disalin ke clipboard.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MallBloc, MallState>(
      builder: (context, mallState) {
        return BlocBuilder<MallProductDetailBloc, MallProductDetailState>(
          builder: (context, detailState) {
            final product = detailState.product;

            return Scaffold(
              backgroundColor: AppColors.canvas,
              body: SafeArea(
                child: Column(
                  children: [
                    _buildTopBar(
                      context,
                      product: product,
                      cartCount: mallState.cartTotalQuantity,
                    ),
                    Expanded(
                      child: _buildBody(context, mallState, detailState),
                    ),
                    if (product != null)
                      _buildStickyBottomBar(
                        context,
                        mallState,
                        detailState,
                        product,
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTopBar(
    BuildContext context, {
    required MallProductEntity? product,
    required int cartCount,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.space2,
        AppSpacing.screenGutter,
        AppSpacing.space1,
      ),
      child: Row(
        children: [
          NineBackButton(
            onPressed: () => unawaited(Navigator.of(context).maybePop()),
          ),
          const SizedBox(width: AppSpacing.space3),
          Expanded(
            child: Text(
              product?.name ?? 'Detail Produk',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.titleMedium,
            ),
          ),
          if (product != null) ...[
            const SizedBox(width: AppSpacing.space2),
            Semantics(
              button: true,
              label: 'Bagikan Produk',
              child: NineSpringTap(
                onTap: () => _shareProduct(context, product),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppRadius.mdRadius,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Icon(
                    TablerIcons.share,
                    size: 18,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(width: AppSpacing.space2),
          MallHeaderCartButton(
            count: cartCount,
            onTap: () => unawaited(context.push(RouteNames.mallCart)),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    MallState mallState,
    MallProductDetailState detailState,
  ) {
    if (detailState.status == MallProductDetailStatus.loading &&
        detailState.product == null) {
      return const NineScreenLoading(message: 'Memuat detail produk...');
    }
    if (detailState.status == MallProductDetailStatus.error &&
        detailState.product == null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpacing.screenGutter),
        child: NineErrorState(
          title: 'Produk Tidak Dapat Dimuat',
          message: detailState.errorMessage ??
              'Terjadi gangguan saat memuat detail produk.',
          onRetry: () => unawaited(Navigator.of(context).maybePop()),
        ),
      );
    }

    final product = detailState.product;
    if (product == null) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.screenGutter),
        child: NineEmptyState(
          title: 'Produk Tidak Ditemukan',
          description: 'Produk mungkin sudah tidak tersedia di katalog.',
          icon: NineIconBox(
            icon: Icon(TablerIcons.package_off),
            size: NineSize.xl,
          ),
        ),
      );
    }

    final gallery = product.resolvedGalleryUrls;
    final warehouseId = mallState.selectedWarehouse?.id;
    final stock = detailState.activeStock(warehouseId);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.space2,
        AppSpacing.screenGutter,
        AppSpacing.space8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (mallState.warehouses.isNotEmpty) ...[
            _buildWarehouseBar(context, mallState, stock),
            const SizedBox(height: AppSpacing.space3),
          ],
          _buildGallery(context, gallery, detailState.selectedPhotoIndex),
          const SizedBox(height: AppSpacing.space3),
          _buildPriceCard(product, detailState, stock),
          if (product.variants.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.space3),
            _buildVariantSelector(context, product, detailState),
          ],
          const SizedBox(height: AppSpacing.space3),
          _buildWorkshopInstallCard(context),
          const SizedBox(height: AppSpacing.space3),
          _buildDescriptionAndSpecs(product),
          const SizedBox(height: AppSpacing.space3),
          _buildReviewsSection(product, detailState.reviews),
        ],
      ),
    );
  }

  Widget _buildWarehouseBar(
    BuildContext context,
    MallState mallState,
    int stock,
  ) {
    final active = mallState.selectedWarehouse ?? mallState.warehouses.first;
    return NineWarehouseBar(
      warehouseName: active.name,
      distanceText: active.distanceText ?? active.city,
      stockCount: stock,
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

  Widget _buildGallery(
    BuildContext context,
    List<String> gallery,
    int selectedIndex,
  ) {
    final safeImages = gallery.isNotEmpty ? gallery : const [''];
    return Stack(
      children: [
        NineCarousel(
          height: 248,
          showArrows: safeImages.length > 1,
          onPageChanged: (idx) => context
              .read<MallProductDetailBloc>()
              .add(SelectProductPhotoEvent(idx)),
          items: List.generate(
            safeImages.length,
            (idx) => NineSpringTap(
              onTap: () => _openFullscreenViewer(context, gallery, idx),
              child: ClipRRect(
                borderRadius: AppRadius.cardRadius,
                child: ColoredBox(
                  color: AppColors.surface,
                  child: MallProductImage(
                    imageUrl: safeImages[idx],
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
        ),
        if (gallery.isNotEmpty)
          Positioned(
            right: AppSpacing.space2,
            bottom: 34,
            child: NineButton.smokedGlass(
              text: 'Perbesar',
              size: NineSize.sm,
              rounded: NineRounded.pill,
              leadingIcon: const Icon(TablerIcons.arrows_maximize, size: 14),
              onPressed: () =>
                  _openFullscreenViewer(context, gallery, selectedIndex),
            ),
          ),
      ],
    );
  }

  Widget _buildPriceCard(
    MallProductEntity product,
    MallProductDetailState detailState,
    int stock,
  ) {
    final activePrice = detailState.activePrice;
    final originalPrice = detailState.activeOriginalPrice;
    final hasDiscount = originalPrice > activePrice;

    return NineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.productName.toUpperCase(),
                      style: AppTextStyles.microHeader,
                    ),
                    const SizedBox(height: AppSpacing.space1),
                    Text(product.name, style: AppTextStyles.h3),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space3),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (hasDiscount)
                    Text(
                      formatMallRupiah(originalPrice),
                      style: AppTextStyles.caption.copyWith(
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  Text(
                    formatMallRupiah(activePrice),
                    style: AppTextStyles.tabularLarge.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space3),
          const Divider(height: 1, color: AppColors.borderSubtle),
          const SizedBox(height: AppSpacing.space3),
          Row(
            children: [
              Expanded(
                child: Text(
                  'SKU: ${detailState.selectedVariant?.sku.isNotEmpty ?? false ? detailState.selectedVariant!.sku : product.sku}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: NineStatusPill(
                  label: stock > 0 ? 'Stok $stock Ready' : 'Stok Habis',
                  tone: stock > 0 ? NineTone.green : NineTone.danger,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVariantSelector(
    BuildContext context,
    MallProductEntity product,
    MallProductDetailState detailState,
  ) {
    return NineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('PILIH VARIAN', style: AppTextStyles.microHeader),
              if (detailState.selectedVariant != null)
                Text(
                  detailState.selectedVariant!.name,
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.successText,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.space2),
          Wrap(
            spacing: AppSpacing.space2,
            runSpacing: AppSpacing.space2,
            children: List.generate(product.variants.length, (idx) {
              final variant = product.variants[idx];
              final selected = detailState.selectedVariantIndex == idx;
              return NineButton(
                text: variant.name,
                size: NineSize.sm,
                variant: selected
                    ? NineButtonVariant.primary
                    : NineButtonVariant.secondary,
                onPressed: () => context
                    .read<MallProductDetailBloc>()
                    .add(SelectProductVariantEvent(idx)),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildWorkshopInstallCard(BuildContext context) {
    return NineCard(
      child: Row(
        children: [
          const NineIconBox(icon: Icon(TablerIcons.tool)),
          const SizedBox(width: AppSpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bisa Pasang di Cabang Bengkel',
                  style: AppTextStyles.labelMedium,
                ),
                Text(
                  'Surabaya, Jakarta, Tangerang • Teknisi Resmi',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.space2),
          NineButton(
            text: 'Booking Pasang',
            size: NineSize.sm,
            variant: NineButtonVariant.secondary,
            onPressed: () => unawaited(context.push(RouteNames.booking)),
          ),
        ],
      ),
    );
  }

  Widget _buildDescriptionAndSpecs(MallProductEntity product) {
    final descriptionText = product.description.isNotEmpty
        ? product.description
        : (product.subtitle.isNotEmpty
            ? product.subtitle
            : 'Suku cadang resmi Nine AutoSeries dengan garansi nasional.');

    final specRows = <NineKeyValueRowData>[
      NineKeyValueRowData(
        label: 'SKU',
        value: product.sku.isNotEmpty ? product.sku : '-',
      ),
      NineKeyValueRowData(label: 'Seri Produk', value: product.productName),
      for (final entry in product.specs.entries)
        NineKeyValueRowData(label: entry.key, value: entry.value),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NineCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('DESKRIPSI', style: AppTextStyles.microHeader),
              const SizedBox(height: AppSpacing.space2),
              Text(descriptionText, style: AppTextStyles.bodyCompact),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.space3),
        NineKeyValueTable(title: 'Spesifikasi Teknis', rows: specRows),
      ],
    );
  }

  Widget _buildReviewsSection(
    MallProductEntity product,
    List<MallProductReviewEntity> reviews,
  ) {
    return NineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('ULASAN PEMBELI', style: AppTextStyles.microHeader),
              if (product.rating > 0)
                Text(
                  '${product.rating.toStringAsFixed(1)} / 5.0',
                  style: AppTextStyles.tabularSmall.copyWith(
                    color: AppColors.gold,
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.space3),
          if (reviews.isEmpty)
            Text(
              'Belum ada ulasan pelanggan untuk produk ini.',
              style: AppTextStyles.bodyCompact,
            )
          else
            Column(
              children: [
                for (int i = 0; i < reviews.length; i++) ...[
                  if (i > 0) const SizedBox(height: AppSpacing.space2),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppSpacing.space3),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: AppRadius.smRadius,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                reviews[i].vehicleModel != null &&
                                        reviews[i].vehicleModel!.isNotEmpty
                                    ? '${reviews[i].authorName} • ${reviews[i].vehicleModel}'
                                    : reviews[i].authorName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelMedium,
                              ),
                            ),
                            Text(
                              '${reviews[i].rating.toStringAsFixed(1)} ★',
                              style: AppTextStyles.tabularSmall.copyWith(
                                color: AppColors.gold,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.space1),
                        Text(
                          reviews[i].comment,
                          style: AppTextStyles.bodyCompact,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildStickyBottomBar(
    BuildContext context,
    MallState mallState,
    MallProductDetailState detailState,
    MallProductEntity product,
  ) {
    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.space3,
        AppSpacing.screenGutter,
        AppSpacing.space4,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          NineQuantityStepper(
            value: detailState.quantity,
            size: NineSize.sm,
            onChanged: (next) => context
                .read<MallProductDetailBloc>()
                .add(ChangeProductQuantityEvent(next)),
          ),
          const SizedBox(width: AppSpacing.space3),
          Expanded(
            child: NineButton(
              text: '+ Keranjang',
              leadingIcon: const Icon(TablerIcons.shopping_cart, size: 16),
              onPressed: () {
                context.read<MallBloc>().add(
                      AddToCartEvent(
                        product: product,
                        quantity: detailState.quantity,
                        selectedVariantName: detailState.selectedVariant?.name,
                      ),
                    );
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${product.name} ditambahkan ke keranjang.'),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
