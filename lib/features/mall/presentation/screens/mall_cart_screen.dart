import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../auth/domain/entities/whatsapp_verification.dart';
import '../../../auth/presentation/widgets/auth_feedback.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/media/nine_art.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../profile/presentation/blocs/profile_bloc.dart';
import '../../domain/entities/mall_entities.dart';
import '../blocs/mall_bloc.dart';
import '../blocs/mall_event.dart';
import '../blocs/mall_state.dart';
import '../widgets/mall_quantity_stepper.dart';
import '../widgets/mall_shared_widgets.dart';
import '../../../../shared/widgets/media/nine_network_image.dart';
import '../../../../shared/widgets/layout/message_card.dart';

/// SCR-11: cart (`/mall/cart`).
class MallCartScreen extends StatelessWidget {
  const MallCartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MallBloc, MallState>(
      listenWhen: (a, b) => a.errorMessage != b.errorMessage && b.errorMessage != null,
      listener: (context, state) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(state.errorMessage!))),
      builder: (context, state) {
        final items = state.cartItems;
        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SafeArea(
            child: Column(
              children: [
                NineSubScreenHeader(
                  title: 'Keranjang Belanja',
                  subtitle: 'Periksa item dan gudang pengiriman',
                  onBack: () => unawaited(Navigator.of(context).maybePop()),
                  trailing: items.isEmpty
                      ? null
                      : NineTinyPill(
                          '${items.length} Produk',
                          style: AppTextStyles.tabularSmall,
                        ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async =>
                        context.read<MallBloc>().add(const RefreshMallCartEvent()),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                      children: items.isEmpty
                          ? [
                              NineMessageCard(
                                art: NineArt.emptyCart,
                                title: 'Keranjang Belanja Masih Kosong',
                                message:
                                    'Jelajahi suku cadang dan lampu berkualitas di Nine Mall.',
                                actionLabel: 'Mulai Belanja',
                                onAction: () => context.go(RouteNames.mall),
                              ),
                            ]
                          : _buildCart(context, state),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildCart(BuildContext context, MallState state) {
    const gap = SizedBox(height: 16);
    final bloc = context.read<MallBloc>();
    final koin = state.isSignedIn
        ? context.select<ProfileBloc, int>((b) => b.state.user.nineKoinBalance)
        : 0;
    return [
      const MallWarehouseBar(),
      gap,
      _SelectAllBar(state: state),
      for (final item in state.cartItems) ...[
        gap,
        _CartItemCard(
          key: ValueKey(item.variantId),
          item: item,
          stock: item.stockFor(state.selectedWarehouse?.id),
        ),
      ],
      if (koin > 0) ...[
        gap,
        MallKoinCard(
          balance: koin,
          enabled: state.useKoin,
          onChanged: (enabled) => bloc.add(ToggleMallCartKoinEvent(enabled)),
        ),
      ],
      gap,
      _SummaryCard(state: state, useKoin: koin > 0 && state.useKoin),
    ];
  }
}

/// Black tick box with a 44px touch target.
class _Tick extends StatelessWidget {
  final bool value;
  final String label;
  final VoidCallback onTap;

  const _Tick({required this.value, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => Semantics(
        checked: value,
        label: label,
        child: InkResponse(
          onTap: () {
            unawaited(HapticFeedback.selectionClick());
            onTap();
          },
          radius: 22,
          child: SizedBox.square(
            dimension: 44,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 120),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: value ? AppColors.ink : AppColors.surface,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    width: 2,
                    color: value ? AppColors.ink : AppColors.brandLightGrey,
                  ),
                ),
                child: value
                    ? const Icon(TablerIcons.check, size: 13, color: AppColors.textInverse)
                    : null,
              ),
            ),
          ),
        ),
      );
}

class _SelectAllBar extends StatelessWidget {
  final MallState state;

  const _SelectAllBar({required this.state});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<MallBloc>();
    final all = state.cartItems.every((i) => i.isSelected);
    final selected = state.selectedCartItems.length;
    return BentoCard(
      padding: const EdgeInsets.only(left: 4, right: 8),
      child: Row(
        children: [
          _Tick(
            value: all,
            label: 'Pilih semua produk',
            onTap: () => bloc.add(ToggleAllCartSelectionEvent(!all)),
          ),
          Expanded(
            child: Text(
              'Pilih Semua ($selected)',
              style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          TextButton(
            onPressed: selected == 0 ? null : () => _confirmRemove(context, selected),
            child: Text(
              'Hapus',
              style: AppTextStyles.bodySmall.copyWith(
                color: selected == 0 ? AppColors.textMuted : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmRemove(BuildContext context, int count) {
    final bloc = context.read<MallBloc>();
    unawaited(
      showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: Text('Hapus $count produk?', style: AppTextStyles.titleMedium),
          content: Text(
            'Produk terpilih akan dikeluarkan dari keranjang.',
            style: AppTextStyles.bodyCompact,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialog).pop(),
              child: Text('Batal', style: AppTextStyles.labelMedium),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(dialog).pop();
                bloc.add(const RemoveSelectedCartItemsEvent());
              },
              child: Text(
                'Ya, Hapus',
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.dangerText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartItemCard extends StatelessWidget {
  final CartItemEntity item;
  final int stock;

  const _CartItemCard({super.key, required this.item, required this.stock});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<MallBloc>();
    final enough = stock >= item.quantity;
    final stockLabel = stock <= 0
        ? 'Stok Habis'
        : enough
            ? 'Stok Tersedia'
            : 'Sisa $stock unit';
    final stockColor = enough && stock > 0 ? AppColors.successText : AppColors.dangerText;
    final label = item.variantLabel;
    return BentoCard(
      padding: const EdgeInsets.fromLTRB(4, 12, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Tick(
            value: item.isSelected,
            label: 'Pilih ${item.product.name}',
            onTap: () => bloc.add(ToggleCartItemSelectionEvent(item.id)),
          ),
          Container(
            width: 68,
            height: 68,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: AppColors.surfaceStudio,
              borderRadius: AppRadius.mdRadius,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: NineNetworkImage(item.imageUrl, width: 80),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                if (label.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    item.isPackage ? 'Isi: $label' : 'Varian: $label',
                    maxLines: item.isPackage ? 2 : 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(TablerIcons.package, size: 12, color: stockColor),
                    const SizedBox(width: 4),
                    Text(stockLabel, style: AppTextStyles.tabularXs.copyWith(color: stockColor)),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      formatMallRupiah(item.unitPrice),
                      style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (item.hasDiscount)
                      Text(
                        formatMallRupiah(item.originalUnitPrice),
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    MallQuantityStepper(
                      value: item.quantity,
                      max: stock.clamp(1, 99),
                      onChanged: (next) => bloc.add(
                        UpdateCartQuantityEvent(
                          cartItemId: item.id,
                          delta: next - item.quantity,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Hapus ${item.product.name}',
                      icon: const Icon(
                        TablerIcons.trash,
                        size: 17,
                        color: AppColors.textSecondary,
                      ),
                      onPressed: () => bloc.add(RemoveCartItemEvent(item.id)),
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

/// N-Coins switch shared by cart and checkout.
class MallKoinCard extends StatelessWidget {
  final int balance;
  final bool enabled;
  final ValueChanged<bool> onChanged;
  final String? hint;

  const MallKoinCard({
    super.key,
    required this.balance,
    required this.enabled,
    required this.onChanged,
    this.hint,
  });

  @override
  Widget build(BuildContext context) => BentoCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: AppRadius.mdRadius,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: const Icon(TablerIcons.coin, size: 20, color: AppColors.gold),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Gunakan N-Coins',
                        style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '$balance Koin',
                        style: AppTextStyles.tabularXs.copyWith(color: AppColors.goldText),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    hint ?? 'Potongan dihitung saat checkout',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            NineSwitch(value: enabled, onChanged: onChanged),
          ],
        ),
      );
}

class _SummaryCard extends StatelessWidget {
  final MallState state;
  final bool useKoin;

  const _SummaryCard({required this.state, required this.useKoin});

  @override
  Widget build(BuildContext context) {
    final subtotal = state.cartSelectedSubtotal;
    final warehouseId = state.selectedWarehouse?.id;
    final selected = state.selectedCartItems;
    final shortage = selected.any((i) => i.stockFor(warehouseId) < i.quantity);
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MallAmountRow(
            label: 'Subtotal Produk (${state.cartSelectedCount} Item):',
            value: formatMallRupiah(subtotal),
          ),
          if (useKoin) ...[
            const SizedBox(height: 12),
            const MallAmountRow(label: 'Potongan N-Coins:', value: 'Dihitung saat checkout'),
          ],
          const Divider(height: 22, color: AppColors.borderSubtle),
          MallAmountRow(label: 'Total Tagihan:', value: formatMallRupiah(subtotal), isTotal: true),
          const SizedBox(height: 4),
          Text(
            'Belum termasuk ongkos kirim',
            style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
          ),
          if (shortage) ...[
            const SizedBox(height: 12),
            Text(
              'Ada produk yang stoknya kurang di gudang ini. Kurangi jumlah, hapus centang, '
              'atau pilih gudang lain.',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.dangerText),
            ),
          ],
          const SizedBox(height: 16),
          NinePillButton(
            label: state.isSignedIn ? 'Lanjut ke Checkout' : 'Masuk untuk Checkout',
            trailing: TablerIcons.arrow_right,
            onPressed: selected.isEmpty || shortage
                ? null
                : state.isSignedIn
                    ? () => unawaited(context.push(RouteNames.mallCheckout))
                    // The guest cart is kept and moves to the account after signing in.
                    : () => openAuthScreen(context, channel: AuthChannel.mall),
          ),
        ],
      ),
    );
  }
}
