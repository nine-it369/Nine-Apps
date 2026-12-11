import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:intl/intl.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/mall_entities.dart';

final NumberFormat _rupiahFormatter = NumberFormat.currency(
  locale: 'id_ID',
  symbol: 'Rp ',
  decimalDigits: 0,
);

String formatMallRupiah(num amount) => _rupiahFormatter.format(amount);

String mallSortOptionLabel(MallSortOption option) {
  switch (option) {
    case MallSortOption.all:
      return 'Semua Produk';
    case MallSortOption.inStock:
      return 'Stok Tersedia';
    case MallSortOption.lowestPrice:
      return 'Harga Termurah';
    case MallSortOption.highestPrice:
      return 'Harga Tertinggi';
  }
}

({String label, NineTone tone}) mallPaymentStatusMeta(
  MallPaymentStatus status,
) {
  switch (status) {
    case MallPaymentStatus.waiting:
      return (label: 'MENUNGGU BAYAR', tone: NineTone.warning);
    case MallPaymentStatus.paid:
      return (label: 'LUNAS', tone: NineTone.green);
    case MallPaymentStatus.expired:
      return (label: 'KADALUWARSA', tone: NineTone.danger);
    case MallPaymentStatus.failed:
      return (label: 'GAGAL', tone: NineTone.danger);
  }
}

({String label, NineTone tone}) mallOrderStatusMeta(MallOrderStatus status) {
  switch (status) {
    case MallOrderStatus.awaitingPayment:
      return (label: 'MENUNGGU BAYAR', tone: NineTone.warning);
    case MallOrderStatus.shipping:
      return (label: 'DALAM PENGIRIMAN', tone: NineTone.info);
    case MallOrderStatus.completed:
      return (label: 'SELESAI', tone: NineTone.green);
    case MallOrderStatus.cancelled:
      return (label: 'DIBATALKAN', tone: NineTone.danger);
  }
}

/// Safe product image renderer (supports HTTP URLs and bundled assets cleanly).
class MallProductImage extends StatelessWidget {
  final String imageUrl;
  final BoxFit fit;

  const MallProductImage({
    super.key,
    required this.imageUrl,
    this.fit = BoxFit.cover,
  });

  @override
  Widget build(BuildContext context) {
    if (imageUrl.isEmpty) {
      return const _MallImageFallback();
    }
    if (imageUrl.startsWith('assets/')) {
      return Image.asset(
        imageUrl,
        fit: fit,
        errorBuilder: (_, _, _) => const _MallImageFallback(),
      );
    }
    return Image.network(
      imageUrl,
      fit: fit,
      errorBuilder: (_, _, _) => const _MallImageFallback(),
    );
  }
}

class _MallImageFallback extends StatelessWidget {
  const _MallImageFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.surfaceStudio,
      alignment: Alignment.center,
      child: const Icon(
        TablerIcons.package,
        size: 28,
        color: AppColors.textMuted,
      ),
    );
  }
}

/// Reusable 44×44 touch-target Cart button with tabular quantity badge.
class MallHeaderCartButton extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  final bool onDark;

  const MallHeaderCartButton({
    super.key,
    required this.count,
    required this.onTap,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = onDark
        ? AppColors.textInverse.withValues(alpha: 0.12)
        : AppColors.obsidian;
    final borderColor = onDark
        ? AppColors.textInverse.withValues(alpha: 0.16)
        : AppColors.obsidian;

    return Semantics(
      button: true,
      label: 'Keranjang Belanja ($count item)',
      child: NineSpringTap(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: AppRadius.mdRadius,
            border: Border.all(color: borderColor),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              const Icon(
                TablerIcons.shopping_cart,
                color: AppColors.textInverse,
                size: 19,
              ),
              if (count > 0)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 18,
                      minHeight: 18,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.space1,
                    ),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: AppRadius.pillRadius,
                    ),
                    child: Text(
                      '$count',
                      style: AppTextStyles.tabularXs.copyWith(
                        color: AppColors.obsidian,
                      ),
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

/// Reusable product card using `NineProductCard` with warehouse stock info.
class MallProductGridCard extends StatelessWidget {
  final MallProductEntity product;
  final int? activeWarehouseId;
  final String? warehouseName;
  final VoidCallback onTap;
  final double? width;
  final bool flashSaleAccent;

  const MallProductGridCard({
    super.key,
    required this.product,
    this.activeWarehouseId,
    this.warehouseName,
    required this.onTap,
    this.width,
    this.flashSaleAccent = false,
  });

  @override
  Widget build(BuildContext context) {
    final stock = product.stockForWarehouse(activeWarehouseId);
    final footerText = stock > 0
        ? '${warehouseName ?? 'Ready'} • Stok $stock'
        : '${warehouseName ?? 'Gudang'} • Cek Stok';

    return NineProductCard(
      width: width,
      title: product.name.isNotEmpty ? product.name : product.productName,
      price: product.effectivePrice,
      originalPrice: product.hasDiscount ? product.price : null,
      discountBadgeText:
          product.hasDiscount ? '-${product.discountPercent}%' : null,
      media: MallProductImage(imageUrl: product.resolvedImageUrl),
      cornerBadge: product.hasDiscount
          ? NineBadge(
              label: '-${product.discountPercent}%',
              tone: NineTone.danger,
              variant: NineBadgeVariant.solid,
            )
          : null,
      footerText: footerText,
      flashSaleAccent: flashSaleAccent,
      onTap: onTap,
    );
  }
}

/// Bottom sheet selector for active fulfillment warehouse.
Future<void> showMallWarehousePickerSheet({
  required BuildContext context,
  required List<MallWarehouseEntity> warehouses,
  required MallWarehouseEntity? selectedWarehouse,
  required ValueChanged<MallWarehouseEntity> onSelected,
}) {
  return NineBottomSheet.show<void>(
    context: context,
    title: 'Pilih Gudang Pengiriman',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < warehouses.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.space2),
          NineRadioSelectionTile(
            title: warehouses[i].name,
            subtitle: warehouses[i].distanceText ??
                (warehouses[i].city.isNotEmpty
                    ? warehouses[i].city
                    : 'Gudang Resmi Nine AutoSeries'),
            leading: const Icon(TablerIcons.building_warehouse),
            selected: selectedWarehouse?.id == warehouses[i].id,
            onTap: () {
              onSelected(warehouses[i]);
              unawaited(Navigator.of(context).maybePop());
            },
          ),
        ],
      ],
    ),
  );
}
