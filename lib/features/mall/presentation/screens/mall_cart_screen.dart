import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../blocs/mall_bloc.dart';
import '../blocs/mall_event.dart';
import '../blocs/mall_state.dart';
import '../widgets/mall_shared_widgets.dart';

/// SCR-11: Mall Cart Screen (`/mall/cart`).
class MallCartScreen extends StatelessWidget {
  const MallCartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MallBloc, MallState>(
      builder: (context, state) {
        final items = state.cartItems;

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SafeArea(
            child: Column(
              children: [
                _buildTopBar(context, items.length),
                Expanded(
                  child: items.isEmpty
                      ? _buildEmptyState(context)
                      : _buildCartBody(context, state),
                ),
                if (items.isNotEmpty) _buildStickyBar(context, state),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context, int itemCount) {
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Keranjang Belanja', style: AppTextStyles.titleMedium),
                Text(
                  'Periksa item dan gudang pengiriman',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          if (itemCount > 0)
            IconButton(
              icon: const Icon(
                TablerIcons.trash,
                size: 20,
                color: AppColors.textSecondary,
              ),
              tooltip: 'Kosongkan Keranjang',
              onPressed: () {
                context.read<MallBloc>().add(const ClearCartEvent());
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Keranjang belanja dikosongkan'),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.screenGutter),
      child: Center(
        child: NineEmptyState(
          title: 'Keranjang Belanja Masih Kosong',
          description:
              'Jelajahi suku cadang dan lampu berkualitas di Nine Mall.',
          icon: const NineIconBox(
            icon: Icon(TablerIcons.shopping_cart_x),
            size: NineSize.xl,
          ),
          action: NineButton(
            text: 'Mulai Belanja',
            onPressed: () => unawaited(Navigator.of(context).maybePop()),
          ),
        ),
      ),
    );
  }

  Widget _buildCartBody(
    BuildContext context,
    MallState state,
  ) {
    final items = state.cartItems;
    final allSelected = items.isNotEmpty && items.every((i) => i.isSelected);
    final selectedWarehouseName =
        state.selectedWarehouse?.name ?? items.first.warehouseName;

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.space2,
        AppSpacing.screenGutter,
        AppSpacing.space6,
      ),
      children: [
        NineWarehouseBar(
          warehouseName: selectedWarehouseName,
          distanceText: state.selectedWarehouse?.city.isNotEmpty ?? false
              ? state.selectedWarehouse!.city
              : 'Unit dikirim dari gudang resmi Nine',
          stockCount: items.length,
          onTap: state.warehouses.isNotEmpty
              ? () => unawaited(
                    showMallWarehousePickerSheet(
                      context: context,
                      warehouses: state.warehouses,
                      selectedWarehouse: state.selectedWarehouse,
                      onSelected: (wh) => context
                          .read<MallBloc>()
                          .add(SelectMallWarehouseEvent(wh)),
                    ),
                  )
              : null,
        ),
        const SizedBox(height: AppSpacing.space2),
        NineCard(
          padding: NineCardPadding.sm,
          child: Row(
            children: [
              NineCheckbox(
                value: allSelected,
                onChanged: (val) => context
                    .read<MallBloc>()
                    .add(ToggleAllCartSelectionEvent(val)),
              ),
              const SizedBox(width: AppSpacing.space2),
              Expanded(
                child: Text(
                  'Pilih Semua (${state.cartSelectedCount})',
                  style: AppTextStyles.labelMedium,
                ),
              ),
              NineButton(
                text: 'Hapus',
                size: NineSize.sm,
                variant: NineButtonVariant.ghost,
                disabled: state.cartSelectedCount == 0,
                onPressed: () => context
                    .read<MallBloc>()
                    .add(const RemoveSelectedCartItemsEvent()),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.space3),
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.space3),
          Column(
            children: [
              NineCartItemCard(
                title: items[i].product.name,
                variantLabel: items[i].selectedVariantName ??
                    'SKU: ${items[i].product.sku}',
                price: items[i].unitPrice,
                originalPrice: items[i].product.hasDiscount
                    ? items[i].product.price
                    : null,
                quantity: items[i].quantity,
                selected: items[i].isSelected,
                thumbnail: MallProductImage(
                  imageUrl: items[i].product.resolvedImageUrl,
                ),
                onSelectedChanged: (_) => context
                    .read<MallBloc>()
                    .add(ToggleCartItemSelectionEvent(items[i].id)),
                onQuantityChanged: (nextQty) {
                  final delta = nextQty - items[i].quantity;
                  if (delta != 0) {
                    context.read<MallBloc>().add(
                          UpdateCartQuantityEvent(
                            cartItemId: items[i].id,
                            delta: delta,
                          ),
                        );
                  }
                },
                onRemove: () => context
                    .read<MallBloc>()
                    .add(RemoveCartItemEvent(items[i].id)),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildStickyBar(BuildContext context, MallState state) {
    return NineStickySummaryBar(
      // Final price (shipping, N-Coins) is calculated by the backend at checkout.
      totalLabel: 'Subtotal (${state.cartSelectedCount} Item)',
      totalAmount: state.cartSelectedSubtotal,
      actionLabel: 'Checkout (${state.cartSelectedCount})',
      disabled: state.cartSelectedCount == 0,
      onAction: () => unawaited(context.push(RouteNames.mallCheckout)),
    );
  }
}
