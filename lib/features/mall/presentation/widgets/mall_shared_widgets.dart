import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:intl/intl.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/mall_entities.dart';
import '../blocs/mall_bloc.dart';
import '../blocs/mall_event.dart';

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
      frameBuilder: (_, child, frame, sync) =>
          sync || frame != null ? child : const _MallImageFallback(),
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
        : AppColors.ink;
    final borderColor = onDark
        ? AppColors.textInverse.withValues(alpha: 0.16)
        : AppColors.ink;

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
            borderRadius: AppRadius.squircleRadius,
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

/// Section title of the prototype, with an optional "Lihat Semua" link.
class MallSectionTitle extends StatelessWidget {
  final String title;
  final String? action;
  final VoidCallback? onAction;

  const MallSectionTitle(this.title, {super.key, this.action, this.onAction});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelMedium.copyWith(
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
        ),
        if (onAction != null)
          Semantics(
            button: true,
            child: InkWell(
              onTap: onAction,
              borderRadius: AppRadius.smRadius,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      action ?? 'Lihat Semua',
                      style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(TablerIcons.arrow_right, size: 13, color: AppColors.ink),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Product card of the prototype: square photo, category, two-line name, prices.
class MallProductGridCard extends StatelessWidget {
  final MallProductEntity product;
  final VoidCallback onTap;

  /// Replaces the category line, e.g. the badge of a highlighted product.
  final String? eyebrow;
  final String? title;

  const MallProductGridCard({
    super.key,
    required this.product,
    required this.onTap,
    this.eyebrow,
    this.title,
  });

  /// Height below the square photo, following the text size of the device.
  static double textHeight(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(116) + 34;

  @override
  Widget build(BuildContext context) {
    final soldOut = product.stock <= 0;
    final top = eyebrow ?? product.categoryName;
    return Semantics(
      button: true,
      child: BentoCard(
        padding: EdgeInsets.zero,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(
                      color: AppColors.surfaceStudio,
                      child: MallProductImage(imageUrl: product.resolvedImageUrl),
                    ),
                    if (soldOut) const ColoredBox(color: Color(0x99FFFFFF)),
                    Positioned(
                      top: 8,
                      left: 8,
                      child: soldOut
                          ? const NineTinyPill(
                              'Stok Habis',
                              background: AppColors.ink,
                              foreground: AppColors.textInverse,
                            )
                          : product.hasDiscount
                              ? NineTinyPill(
                                  '-${product.discountPercent}%',
                                  background: AppColors.danger,
                                  foreground: AppColors.textInverse,
                                )
                              : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (top.isNotEmpty)
                      Text(
                        top.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: eyebrow != null ? AppColors.limeText : AppColors.textSecondary,
                        ),
                      ),
                    const SizedBox(height: 2),
                    Text(
                      title ?? product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    if (product.subtitle.isNotEmpty)
                      Text(
                        product.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                      ),
                    const Spacer(),
                    const Divider(height: 9, thickness: 1, color: AppColors.borderSubtle),
                    if (product.hasDiscount)
                      Text(
                        formatMallRupiah(product.price),
                        maxLines: 1,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatMallRupiah(product.effectivePrice),
                        style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w800),
                      ),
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

/// Grid geometry shared by the box and sliver product grids: two columns on
/// phones, more on tablets.
SliverGridDelegate mallProductGridDelegate(BuildContext context, double width) {
  final columns = width >= 700 ? 4 : (width >= 540 ? 3 : 2);
  final cardWidth = (width - 12 * (columns - 1)) / columns;
  return SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: columns,
    mainAxisSpacing: 12,
    crossAxisSpacing: 12,
    mainAxisExtent: cardWidth + MallProductGridCard.textHeight(context),
  );
}

class MallProductGrid extends StatelessWidget {
  final List<MallProductEntity> products;
  final ValueChanged<MallProductEntity> onOpen;

  const MallProductGrid({super.key, required this.products, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => GridView.builder(
        shrinkWrap: true,
        primary: false,
        padding: EdgeInsets.zero,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: products.length,
        gridDelegate: mallProductGridDelegate(context, constraints.maxWidth),
        itemBuilder: (_, i) => MallProductGridCard(
          key: ValueKey(products[i].id),
          product: products[i],
          onTap: () => onOpen(products[i]),
        ),
      ),
    );
  }
}

/// Same shape as the product grid while the first page loads.
class MallProductGridSkeleton extends StatelessWidget {
  final int count;

  const MallProductGridSkeleton({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Memuat produk',
      child: LayoutBuilder(
        builder: (context, constraints) => GridView.builder(
          shrinkWrap: true,
          primary: false,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: count,
          gridDelegate: mallProductGridDelegate(context, constraints.maxWidth),
          itemBuilder: (_, _) => const BentoCard(
            padding: EdgeInsets.zero,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AspectRatio(
                  aspectRatio: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(15)),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SkeletonLine(width: 60),
                      _SkeletonLine(),
                      _SkeletonLine(width: 90),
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

class _SkeletonLine extends StatelessWidget {
  final double? width;

  const _SkeletonLine({this.width});

  @override
  Widget build(BuildContext context) => Container(
        width: width,
        height: 10,
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceSubtle,
          borderRadius: BorderRadius.circular(5),
        ),
      );
}

/// Active warehouse with a picker. With [summary] it is the tall catalog
/// version, without it the slim "Unit dikirim dari …" line.
class MallWarehouseBar extends StatelessWidget {
  final String? summary;

  const MallWarehouseBar({super.key, this.summary});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<MallBloc>().state;
    if (state.warehouses.isEmpty) return const SizedBox.shrink();
    final active = state.selectedWarehouse ?? state.warehouses.first;
    final summary = this.summary;
    final canChange = state.warehouses.length > 1;
    void open() => unawaited(
          showMallWarehousePickerSheet(
            context: context,
            warehouses: state.warehouses,
            selectedWarehouse: active,
            onSelected: (w) => context.read<MallBloc>().add(SelectMallWarehouseEvent(w)),
          ),
        );
    const strong = TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink);
    return BentoCard(
      backgroundColor: summary == null ? AppColors.surface : AppColors.surfaceMuted,
      padding: summary == null
          ? const EdgeInsets.symmetric(horizontal: 14, vertical: 12)
          : const EdgeInsets.all(12),
      onTap: canChange ? open : null,
      child: Row(
        children: [
          if (summary == null)
            const Icon(TablerIcons.building_warehouse, size: 16, color: AppColors.ink)
          else
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppRadius.mdRadius,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: const Icon(TablerIcons.building_warehouse, size: 16, color: AppColors.ink),
            ),
          const SizedBox(width: 10),
          Expanded(
            child: summary == null
                ? Text.rich(
                    TextSpan(
                      text: 'Unit dikirim dari ',
                      children: [TextSpan(text: active.name, style: strong)],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'DIKIRIM DARI GUDANG',
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        active.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelMedium.merge(strong),
                      ),
                    ],
                  ),
          ),
          if (summary != null && summary.isNotEmpty) ...[
            const SizedBox(width: 8),
            Text(
              summary,
              style: AppTextStyles.caption.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.successText,
              ),
            ),
          ],
          if (canChange) ...[
            const SizedBox(width: 6),
            const Icon(TablerIcons.chevron_down, size: 15, color: AppColors.ink),
          ],
        ],
      ),
    );
  }
}

/// Dark pill when selected, slate otherwise.
class MallFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool onDark;

  const MallFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.onDark = false,
  });

  @override
  Widget build(BuildContext context) {
    final background = onDark
        ? (selected ? AppColors.primary : AppColors.textInverse.withValues(alpha: 0.15))
        : (selected ? AppColors.ink : AppColors.surfaceSubtle);
    final foreground = onDark
        ? (selected ? AppColors.ink : AppColors.textInverse)
        : (selected ? AppColors.textInverse : AppColors.ink);
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: background,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                color: foreground,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class MallGuaranteeCard extends StatelessWidget {
  const MallGuaranteeCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      backgroundColor: AppColors.surfaceMuted,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(TablerIcons.shield_check, size: 15, color: AppColors.successText),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Garansi Tukar Baru 1–2 Tahun',
                  style: AppTextStyles.tabularSmall.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Gratis konsultasi teknis & bisa instalasi langsung di cabang bengkel resmi.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

/// Centered message in a card, for empty and failed lists.
class MallMessageCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  const MallMessageCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          Icon(icon, size: 26, color: AppColors.textSecondary),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          if (onAction != null) ...[
            const SizedBox(height: 14),
            NinePillButton(label: actionLabel ?? 'Coba Lagi', height: 44, onPressed: onAction),
          ],
        ],
      ),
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

/// Label and amount of a bill; the total is larger and green.
class MallAmountRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isTotal;
  final Color? valueColor;

  const MallAmountRow({
    super.key,
    required this.label,
    required this.value,
    this.isTotal = false,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: isTotal
                  ? AppTextStyles.tabularMedium
                  : AppTextStyles.bodyCompact.copyWith(color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(width: 12),
          Text(
            value,
            style: isTotal
                ? AppTextStyles.tabularMedium.copyWith(color: AppColors.successText)
                : AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: valueColor ?? AppColors.ink,
                  ),
          ),
        ],
      );
}
