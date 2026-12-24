import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../shared/widgets/media/nine_art.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../garage/presentation/booking_args.dart';
import '../../domain/entities/mall_entities.dart';
import '../blocs/mall_bloc.dart';
import '../blocs/mall_event.dart';
import '../blocs/mall_product_detail_bloc.dart';
import '../blocs/mall_state.dart';
import '../widgets/mall_quantity_stepper.dart';
import '../widgets/mall_shared_widgets.dart';
import '../../../../shared/widgets/controls/filter_pill.dart';
import '../../../../shared/widgets/media/nine_network_image.dart';
import '../../../../shared/widgets/layout/message_card.dart';

/// SCR-10C: product detail (`/mall/product/:id`).
class MallProductDetailScreen extends StatelessWidget {
  const MallProductDetailScreen({super.key});

  void _share(BuildContext context, MallProductEntity product, int price) {
    final text = [
      '${product.name} (${formatMallRupiah(price)}) — Nine Mall Official Store',
      if (product.slug.isNotEmpty) 'https://mall.nine.co.id/products/${product.slug}',
    ].join('\n');
    unawaited(Clipboard.setData(ClipboardData(text: text)));
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Info produk disalin ke clipboard.')));
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<MallBloc, MallState>(
      // Stock belongs to a warehouse.
      listenWhen: (a, b) => a.selectedWarehouse?.id != b.selectedWarehouse?.id,
      listener: (context, mall) {
        final bloc = context.read<MallProductDetailBloc>();
        final id = bloc.state.product?.id;
        if (id == null) return;
        bloc.add(
          LoadMallProductDetailEvent(productId: id, warehouseId: mall.selectedWarehouse?.id),
        );
      },
      child: BlocBuilder<MallProductDetailBloc, MallProductDetailState>(
        builder: (context, state) {
          final product = state.product;
          final mall = context.watch<MallBloc>().state;
          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: SafeArea(
              child: Column(
                children: [
                  _Header(title: product?.name, cartCount: mall.cartTotalQuantity),
                  Expanded(child: _buildBody(context, state, mall)),
                  if (product != null)
                    _ActionBar(
                      state: state,
                      stock: state.activeStock(mall.selectedWarehouse?.id),
                      onShare: () => _share(context, product, state.activePrice),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, MallProductDetailState state, MallState mall) {
    final product = state.product;
    if (product == null) {
      if (state.status == MallProductDetailStatus.error) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.topCenter,
            child: NineMessageCard(
              art: NineArt.order,
              title: 'Produk Tidak Dapat Dimuat',
              message: state.errorMessage ?? 'Terjadi gangguan saat memuat detail produk.',
              actionLabel: 'Kembali',
              onAction: () => unawaited(Navigator.of(context).maybePop()),
            ),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    final stock = state.activeStock(mall.selectedWarehouse?.id);
    const gap = SizedBox(height: 16);
    const side = EdgeInsets.symmetric(horizontal: 16);
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 4, bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(padding: side, child: MallWarehouseBar()),
          gap,
          _Gallery(
            key: ValueKey(state.selectedVariant?.id ?? product.id),
            photos: state.gallery,
          ),
          gap,
          Padding(
            padding: side,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _PriceCard(product: product, state: state, stock: stock),
                if (product.variants.isNotEmpty) ...[
                  gap,
                  _VariantCard(product: product, state: state, stock: stock),
                ],
                gap,
                _InstallCard(variantId: product.id),
                gap,
                _DescriptionCard(product: product),
                gap,
                _ReviewsCard(product: product, reviews: state.reviews),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String? title;
  final int cartCount;

  const _Header({required this.title, required this.cartCount});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(
          children: [
            NineSquareIconButton(
              icon: TablerIcons.chevron_left,
              tooltip: 'Kembali',
              onPressed: () => unawaited(Navigator.of(context).maybePop()),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title ?? 'Detail Produk',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.tabularMedium,
              ),
            ),
            const SizedBox(width: 12),
            MallHeaderCartButton(
              count: cartCount,
              onTap: () => unawaited(context.push(RouteNames.mallCart)),
            ),
          ],
        ),
      );
}

/// Edge-to-edge photo pager with counter, zoom view and thumbnails.
class _Gallery extends StatefulWidget {
  final List<String> photos;

  const _Gallery({super.key, required this.photos});

  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  final _pages = PageController();
  int _index = 0;

  @override
  void didUpdateWidget(covariant _Gallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_index >= widget.photos.length) _index = 0;
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _openFullscreen() => unawaited(
        showDialog<void>(
          context: context,
          useSafeArea: false,
          builder: (_) => _FullscreenPhotos(photos: widget.photos, initialIndex: _index),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final photos = widget.photos;
    if (photos.isEmpty) {
      return const SizedBox(height: 240, child: NineNetworkImage('', width: 0));
    }
    return Column(
      children: [
        Container(
          height: MediaQuery.sizeOf(context).width.clamp(240.0, 340.0),
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border.symmetric(horizontal: BorderSide(color: AppColors.borderSubtle)),
          ),
          child: Stack(
            children: [
              PageView.builder(
                controller: _pages,
                itemCount: photos.length,
                onPageChanged: (i) => setState(() => _index = i),
                itemBuilder: (_, i) => Semantics(
                  button: true,
                  label: 'Perbesar foto ${i + 1}',
                  child: GestureDetector(
                    onTap: _openFullscreen,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: NineNetworkImage(photos[i], width: MediaQuery.sizeOf(context).width, fit: BoxFit.contain),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 12,
                bottom: 12,
                child: NineTinyPill(
                  '${_index + 1}/${photos.length} Foto',
                  background: const Color(0xA6000000),
                  foreground: AppColors.textInverse,
                ),
              ),
              Positioned(
                right: 12,
                bottom: 8,
                child: Material(
                  color: const Color(0xA6000000),
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: _openFullscreen,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 44),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            TablerIcons.arrows_maximize,
                            size: 13,
                            color: AppColors.textInverse,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Perbesar',
                            style: AppTextStyles.tabularXs.copyWith(color: AppColors.textInverse),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (photos.length > 1) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 68,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: photos.length,
              separatorBuilder: (_, _) => const SizedBox(width: 12),
              itemBuilder: (_, i) => SizedBox(
                width: 68,
                child: BentoCard(
                  padding: const EdgeInsets.all(4),
                  borderColor: i == _index ? AppColors.primary : null,
                  borderWidth: i == _index ? 2 : 1,
                  onTap: () => _pages.jumpToPage(i),
                  child: NineNetworkImage(photos[i], width: 68, fit: BoxFit.contain),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _FullscreenPhotos extends StatefulWidget {
  final List<String> photos;
  final int initialIndex;

  const _FullscreenPhotos({required this.photos, required this.initialIndex});

  @override
  State<_FullscreenPhotos> createState() => _FullscreenPhotosState();
}

class _FullscreenPhotosState extends State<_FullscreenPhotos> {
  late final _pages = PageController(initialPage: widget.initialIndex);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.obsidian,
        body: SafeArea(
          child: Stack(
            children: [
              PageView(
                controller: _pages,
                children: [
                  for (final photo in widget.photos)
                    InteractiveViewer(
                      maxScale: 4,
                      child: Center(
                        child: NineNetworkImage(photo, width: 2 * MediaQuery.sizeOf(context).width, fit: BoxFit.contain),
                      ),
                    ),
                ],
              ),
              Positioned(
                top: 12,
                right: 12,
                child: IconButton.filled(
                  tooltip: 'Tutup',
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.textInverse.withValues(alpha: 0.15),
                    foregroundColor: AppColors.textInverse,
                  ),
                  icon: const Icon(TablerIcons.x, size: 20),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ],
          ),
        ),
      );
}

class _PriceCard extends StatelessWidget {
  final MallProductEntity product;
  final MallProductDetailState state;
  final int stock;

  const _PriceCard({required this.product, required this.state, required this.stock});

  @override
  Widget build(BuildContext context) {
    final price = state.activePrice;
    final original = state.activeOriginalPrice;
    final sku = state.selectedVariant?.sku ?? '';
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  product.name,
                  style: AppTextStyles.tabularMedium.copyWith(height: 1.35),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (original > price)
                    Text(
                      formatMallRupiah(original),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                  Text(
                    formatMallRupiah(price),
                    style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 22, color: AppColors.borderSubtle),
          Row(
            children: [
              Icon(
                TablerIcons.package,
                size: 15,
                color: stock > 0 ? AppColors.successText : AppColors.dangerText,
              ),
              const SizedBox(width: 8),
              Text(
                stock > 0 ? 'Stok $stock Unit' : 'Stok Habis',
                style: AppTextStyles.tabularSmall.copyWith(
                  color: stock > 0 ? AppColors.successText : AppColors.dangerText,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'SKU ${sku.isNotEmpty ? sku : product.sku}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

const _cardTitle = TextStyle(fontWeight: FontWeight.w700, letterSpacing: 0.6);

class _VariantCard extends StatelessWidget {
  final MallProductEntity product;
  final MallProductDetailState state;
  final int stock;

  const _VariantCard({required this.product, required this.state, required this.stock});

  @override
  Widget build(BuildContext context) {
    final selected = state.selectedVariant;
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Pilih Varian', style: AppTextStyles.labelMedium.merge(_cardTitle)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  selected?.displayName ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.limeText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (index, variant) in product.variants.indexed)
                _VariantChip(
                  variant: variant,
                  selected: variant.id == selected?.id,
                  onTap: () => context
                      .read<MallProductDetailBloc>()
                      .add(SelectProductVariantEvent(index)),
                ),
            ],
          ),
          if (stock <= 0) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.errorSurface.withValues(alpha: 0.6),
                borderRadius: AppRadius.mdRadius,
              ),
              child: Row(
                children: [
                  const Icon(TablerIcons.alert_circle, size: 15, color: AppColors.dangerText),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Stok di gudang ini sedang habis. Pilih varian atau gudang lain.',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.dangerText),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VariantChip extends StatelessWidget {
  final MallProductVariantOptionEntity variant;
  final bool selected;
  final VoidCallback onTap;

  const _VariantChip({required this.variant, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final soldOut = variant.stock <= 0;
    return Semantics(
      button: true,
      selected: selected,
      label: soldOut ? '${variant.displayName}, stok habis' : variant.displayName,
      excludeSemantics: true,
      child: Material(
        color: selected ? AppColors.limeWash : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdRadius,
          side: BorderSide(
            color: selected ? AppColors.primary : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  variant.displayName,
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: soldOut ? AppColors.textMuted : AppColors.ink,
                  ),
                ),
                if (soldOut)
                  Text(
                    'Habis',
                    style: AppTextStyles.caption.copyWith(color: AppColors.dangerText),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InstallCard extends StatelessWidget {
  final int variantId;

  const _InstallCard({required this.variantId});

  @override
  Widget build(BuildContext context) => BentoCard(
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: AppRadius.mdRadius,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: const Icon(TablerIcons.tool, size: 16, color: AppColors.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bisa Pasang di Cabang Bengkel',
                    style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    'Teknisi resmi Nine Garage',
                    style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            FilterPill(
              label: 'Booking Pasang',
              selected: true,
              onTap: () => unawaited(
                context.push(RouteNames.booking, extra: BookingArgs(variantId: variantId)),
              ),
            ),
          ],
        ),
      );
}

class _DescriptionCard extends StatefulWidget {
  final MallProductEntity product;

  const _DescriptionCard({required this.product});

  @override
  State<_DescriptionCard> createState() => _DescriptionCardState();
}

class _DescriptionCardState extends State<_DescriptionCard> {
  static const _foldAt = 220;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final text = product.description.isNotEmpty ? product.description : product.subtitle;
    final specs = product.specs.entries.toList();
    final foldable = text.length > _foldAt || '\n'.allMatches(text).length > 5;
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Deskripsi', style: AppTextStyles.labelMedium.merge(_cardTitle)),
          const SizedBox(height: 8),
          Text(
            text.isEmpty ? 'Suku cadang resmi Nine AutoSeries.' : text,
            maxLines: foldable && !_expanded ? 5 : null,
            overflow: foldable && !_expanded ? TextOverflow.ellipsis : null,
            style: AppTextStyles.bodyCompact.copyWith(
              color: AppColors.textSecondary,
              height: 1.55,
            ),
          ),
          if (foldable)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => setState(() => _expanded = !_expanded),
                child: Text(
                  _expanded ? 'Tutup' : 'Baca Selengkapnya',
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.limeText,
                  ),
                ),
              ),
            ),
          if (specs.isNotEmpty) ...[
            const Divider(height: 24, color: AppColors.borderSubtle),
            Text('Spesifikasi', style: AppTextStyles.labelMedium.merge(_cardTitle)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: AppRadius.mdRadius,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                children: [
                  for (final (index, spec) in specs.indexed)
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        border: index == 0
                            ? null
                            : const Border(top: BorderSide(color: AppColors.borderSubtle)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              spec.key,
                              style: AppTextStyles.bodyCompact.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 3,
                            child: Text(
                              spec.value,
                              textAlign: TextAlign.end,
                              style: AppTextStyles.labelMedium.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ReviewsCard extends StatelessWidget {
  final MallProductEntity product;
  final List<MallProductReviewEntity> reviews;

  const _ReviewsCard({required this.product, required this.reviews});

  @override
  Widget build(BuildContext context) {
    final average = reviews.isEmpty
        ? product.rating
        : reviews.fold(0.0, (sum, r) => sum + r.rating) / reviews.length;
    final muted = AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary, height: 1.5);
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Ulasan Pembeli', style: AppTextStyles.labelMedium.merge(_cardTitle)),
              ),
              if (average > 0)
                Text(
                  '★ ${average.toStringAsFixed(1)} / 5.0',
                  style: AppTextStyles.tabularXs.copyWith(color: AppColors.goldText),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (reviews.isEmpty) Text('Belum ada ulasan untuk produk ini.', style: muted),
          for (final (index, review) in reviews.indexed)
            Container(
              margin: EdgeInsets.only(top: index == 0 ? 0 : 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: AppRadius.mdRadius,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          [
                            review.authorName,
                            if (review.vehicleModel?.isNotEmpty ?? false) review.vehicleModel!,
                          ].join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                      Text(
                        '★' * review.rating.round().clamp(0, 5),
                        semanticsLabel: '${review.rating.round()} dari 5 bintang',
                        style: AppTextStyles.caption.copyWith(color: AppColors.gold),
                      ),
                    ],
                  ),
                  if (review.comment.isNotEmpty) Text(review.comment, style: muted),
                  if (review.createdAt != null)
                    Text(DateTimeUtils.dayAndDate(review.createdAt!), style: AppTextStyles.caption),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ActionBar extends StatelessWidget {
  final MallProductDetailState state;
  final int stock;
  final VoidCallback onShare;

  const _ActionBar({required this.state, required this.stock, required this.onShare});

  @override
  Widget build(BuildContext context) {
    final product = state.product!;
    final max = stock.clamp(1, 99);
    final quantity = state.quantity.clamp(1, max);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Row(
        children: [
          MallQuantityStepper(
            value: quantity,
            max: max,
            onChanged: (next) =>
                context.read<MallProductDetailBloc>().add(ChangeProductQuantityEvent(next)),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: NinePillButton(
              label: stock > 0 ? '+ Keranjang' : 'Stok Habis',
              leading: TablerIcons.shopping_cart,
              onPressed: stock <= 0
                  ? null
                  : () {
                      context.read<MallBloc>().add(
                            AddToCartEvent(
                              product: product,
                              variant: state.selectedVariant,
                              quantity: quantity,
                            ),
                          );
                      unawaited(HapticFeedback.successNotification());
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(
                            content: Text('${product.name} ditambahkan ke keranjang.'),
                            // Bars with an action stay until tapped by default and would
                            // cover the buttons below.
                            persist: false,
                            action: SnackBarAction(
                              label: 'Lihat',
                              textColor: AppColors.primary,
                              onPressed: () => unawaited(context.push(RouteNames.mallCart)),
                            ),
                          ),
                        );
                    },
            ),
          ),
          const SizedBox(width: 8),
          NineSquareIconButton(
            icon: TablerIcons.share,
            tooltip: 'Bagikan Produk',
            onPressed: onShare,
          ),
        ],
      ),
    );
  }
}
