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
import '../../../profile/domain/entities/customer_address_entity.dart';
import '../../../profile/presentation/blocs/profile_bloc.dart';
import '../../../profile/presentation/blocs/profile_state.dart';
import '../../domain/entities/mall_entities.dart';
import '../blocs/mall_bloc.dart';
import '../blocs/mall_checkout_bloc.dart';
import '../blocs/mall_event.dart';
import '../blocs/mall_state.dart';
import '../widgets/mall_shared_widgets.dart';

/// SCR-12: Mall Checkout Screen (`/mall/checkout`).
/// Every amount comes from `POST /orders/preview`; couriers from its
/// `available_services`; payment methods from `GET /payment-methods`.
class MallCheckoutScreen extends StatefulWidget {
  const MallCheckoutScreen({super.key});

  @override
  State<MallCheckoutScreen> createState() => _MallCheckoutScreenState();
}

class _MallCheckoutScreenState extends State<MallCheckoutScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _start();
    });
  }

  CustomerAddressEntity? _primaryAddress(ProfileState profState) {
    if (profState.addresses.isEmpty) return null;
    for (final addr in profState.addresses) {
      if (addr.isPrimary) return addr;
    }
    return profState.addresses.first;
  }

  void _start() {
    final mall = context.read<MallBloc>().state;
    final profile = context.read<ProfileBloc>().state;
    context.read<MallCheckoutBloc>().add(
          StartMallCheckoutEvent(
            items: mall.selectedCartItems,
            addressId: _primaryAddress(profile)?.id,
            warehouseId: mall.selectedWarehouse?.id,
            availableKoin: profile.user.nineKoinBalance,
          ),
        );
  }

  void _onCheckoutChanged(BuildContext context, MallCheckoutState state) {
    final session = state.paymentSession;
    if (state.status == MallCheckoutStatus.paymentReady && session != null) {
      context.read<MallBloc>().add(const RemoveSelectedCartItemsEvent());
      context.pushReplacement(RouteNames.mallPaymentPath(session.orderNumber), extra: session);
      return;
    }
    final message = state.errorMessage;
    if (message != null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final mallState = context.watch<MallBloc>().state;
    return BlocListener<ProfileBloc, ProfileState>(
      listenWhen: (prev, curr) => prev.addresses != curr.addresses,
      listener: (_, _) => _start(),
      child: BlocConsumer<MallCheckoutBloc, MallCheckoutState>(
        listenWhen: (prev, curr) =>
            prev.status != curr.status || prev.errorMessage != curr.errorMessage,
        listener: _onCheckoutChanged,
        builder: (context, checkout) {
          final primaryAddr = _primaryAddress(context.watch<ProfileBloc>().state);
          final preview = checkout.preview;
          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: SafeArea(
              child: Column(
                children: [
                  _buildTopBar(context),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.screenGutter,
                        AppSpacing.space2,
                        AppSpacing.screenGutter,
                        AppSpacing.space8,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildWarehouseCard(context, mallState),
                          const SizedBox(height: AppSpacing.space3),
                          _buildAddressSection(context, primaryAddr),
                          const SizedBox(height: AppSpacing.space3),
                          _buildItemsSummary(checkout.items),
                          if (checkout.status == MallCheckoutStatus.loading)
                            const Padding(
                              padding: EdgeInsets.all(AppSpacing.space6),
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          if (checkout.status == MallCheckoutStatus.error)
                            Padding(
                              padding: const EdgeInsets.only(top: AppSpacing.space3),
                              child: NineErrorState(
                                title: 'Checkout Belum Bisa Diproses',
                                message: checkout.errorMessage ?? 'Silakan coba lagi.',
                                onRetry: _start,
                              ),
                            ),
                          if (preview != null) ...[
                            for (final issue in preview.stockIssues) ...[
                              const SizedBox(height: AppSpacing.space3),
                              NineAlert(tone: NineTone.warning, description: issue),
                            ],
                            const SizedBox(height: AppSpacing.space3),
                            _buildShippingSection(context, checkout),
                            if (checkout.availableKoin > 0) ...[
                              const SizedBox(height: AppSpacing.space3),
                              NineSwitchTile(
                                value: checkout.useKoin,
                                leading: const NineIconBox(
                                  icon: Icon(TablerIcons.coin),
                                  tone: NineTone.gold,
                                ),
                                title: 'Gunakan N-Coins',
                                subtitle: 'Saldo ${checkout.availableKoin} koin',
                                onChanged: (enabled) => context
                                    .read<MallCheckoutBloc>()
                                    .add(ToggleMallKoinEvent(enabled)),
                              ),
                            ],
                            const SizedBox(height: AppSpacing.space3),
                            _buildPaymentSection(context, checkout),
                            const SizedBox(height: AppSpacing.space3),
                            _buildBillingBreakdown(preview),
                          ],
                        ],
                      ),
                    ),
                  ),
                  NineStickySummaryBar(
                    totalAmount: preview?.grandTotal ?? 0,
                    savingsText: (preview?.koinDiscount ?? 0) > 0
                        ? 'Diskon N-Coins -${formatMallRupiah(preview!.koinDiscount)}'
                        : null,
                    actionLabel: 'Bayar Sekarang',
                    loading: checkout.status == MallCheckoutStatus.submitting || checkout.isPreviewing,
                    disabled: !checkout.canSubmit,
                    onAction: () =>
                        context.read<MallCheckoutBloc>().add(const SubmitMallCheckoutEvent()),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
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
                Text('Checkout Pesanan', style: AppTextStyles.titleMedium),
                Text(
                  'Konfirmasi alamat, kurir & tagihan pesanan',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWarehouseCard(BuildContext context, MallState mallState) {
    final warehouseName = mallState.selectedWarehouse?.name ??
        (mallState.cartItems.isNotEmpty ? mallState.cartItems.first.warehouseName : '-');
    return NineCard(
      child: Row(
        children: [
          const NineIconBox(
            icon: Icon(TablerIcons.building_warehouse),
          ),
          const SizedBox(width: AppSpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DIKIRIM DARI', style: AppTextStyles.microHeader),
                Text(
                  warehouseName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelLarge,
                ),
              ],
            ),
          ),
          NineButton(
            text: 'Ubah',
            size: NineSize.sm,
            variant: NineButtonVariant.ghost,
            onPressed: () => unawaited(Navigator.of(context).maybePop()),
          ),
        ],
      ),
    );
  }

  Widget _buildAddressSection(
    BuildContext context,
    CustomerAddressEntity? primaryAddr,
  ) {
    return NineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                TablerIcons.map_pin,
                size: 18,
                color: AppColors.successText,
              ),
              const SizedBox(width: AppSpacing.space2),
              Expanded(
                child: Text(
                  primaryAddr?.label ?? 'Alamat Pengiriman',
                  style: AppTextStyles.labelLarge,
                ),
              ),
              NineButton(
                text: primaryAddr != null ? 'Ubah' : 'Tambah',
                size: NineSize.sm,
                variant: NineButtonVariant.ghost,
                onPressed: () =>
                    unawaited(context.push(RouteNames.savedAddresses)),
              ),
            ],
          ),
          const Divider(
            height: AppSpacing.space4,
            color: AppColors.borderSubtle,
          ),
          if (primaryAddr != null) ...[
            Text(
              '${primaryAddr.recipientName} (${primaryAddr.phone})',
              style: AppTextStyles.labelMedium,
            ),
            const SizedBox(height: AppSpacing.space1),
            Text(
              '${primaryAddr.fullAddress}, ${primaryAddr.city ?? ''} ${primaryAddr.postalCode ?? ''}',
              style: AppTextStyles.bodyCompact,
            ),
          ] else
            Text(
              'Tambahkan alamat pengiriman terlebih dahulu untuk menghitung ongkos kirim.',
              style: AppTextStyles.bodyCompact,
            ),
        ],
      ),
    );
  }

  Widget _buildItemsSummary(List<CartItemEntity> items) {
    return NineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'PRODUK YANG DIBELI (${items.length})',
            style: AppTextStyles.microHeader,
          ),
          const SizedBox(height: AppSpacing.space3),
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0)
              const Divider(
                height: AppSpacing.space4,
                color: AppColors.borderSubtle,
              ),
            Row(
              children: [
                ClipRRect(
                  borderRadius: AppRadius.smRadius,
                  child: SizedBox(
                    width: 48,
                    height: 48,
                    child: MallProductImage(
                      imageUrl: items[i].product.resolvedImageUrl,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        items[i].product.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelMedium,
                      ),
                      Text(
                        '${items[i].quantity} x ${formatMallRupiah(items[i].unitPrice)}',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.space2),
                Text(
                  formatMallRupiah(items[i].subtotal),
                  style: AppTextStyles.tabularSmall,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildShippingSection(BuildContext context, MallCheckoutState checkout) {
    final preview = checkout.preview!;
    final options = preview.shippingOptions.isNotEmpty
        ? preview.shippingOptions
        : [?preview.selectedShipping];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NineSectionHeader(title: 'METODE PENGIRIMAN'),
        const SizedBox(height: AppSpacing.space2),
        if (options.isEmpty)
          Text(
            'Belum ada kurir yang melayani alamat ini.',
            style: AppTextStyles.bodyCompact,
          ),
        for (int i = 0; i < options.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.space2),
          NineRadioSelectionTile(
            title: '${options[i].courierName} ${options[i].serviceType}'.trim(),
            subtitle: [
              if (options[i].etd.isNotEmpty) 'Estimasi ${options[i].etd}',
              if (options[i].cost == 0) 'GRATIS' else formatMallRupiah(options[i].cost),
            ].join(' • '),
            leading: const Icon(TablerIcons.truck_delivery),
            selected: options[i].sameService(checkout.selectedShipping),
            onTap: () =>
                context.read<MallCheckoutBloc>().add(SelectMallShippingEvent(options[i])),
          ),
        ],
      ],
    );
  }

  Widget _buildPaymentSection(BuildContext context, MallCheckoutState checkout) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const NineSectionHeader(title: 'METODE PEMBAYARAN'),
        const SizedBox(height: AppSpacing.space2),
        for (int i = 0; i < checkout.paymentMethods.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.space2),
          NineRadioSelectionTile(
            title: checkout.paymentMethods[i].name,
            subtitle: checkout.paymentMethods[i].description,
            leading: Icon(
              checkout.paymentMethods[i].isQris ? TablerIcons.qrcode : TablerIcons.building_bank,
            ),
            selected: checkout.selectedPaymentSlug == checkout.paymentMethods[i].slug,
            onTap: () => context
                .read<MallCheckoutBloc>()
                .add(SelectMallPaymentMethodEvent(checkout.paymentMethods[i].slug)),
          ),
        ],
      ],
    );
  }

  Widget _buildBillingBreakdown(MallOrderPreviewEntity preview) {
    NineKeyValueRowData minus(String label, int value) => NineKeyValueRowData(
          label: label,
          value: '-${formatMallRupiah(value)}',
          valueTone: NineTone.green,
        );
    final rows = <NineKeyValueRowData>[
      NineKeyValueRowData(label: 'Subtotal Produk', value: formatMallRupiah(preview.subtotal)),
      if (preview.productDiscount > 0) minus('Diskon Produk', preview.productDiscount),
      NineKeyValueRowData(
        label: 'Ongkos Kirim',
        value: preview.shippingCost == 0 ? 'GRATIS' : formatMallRupiah(preview.shippingCost),
        valueTone: preview.shippingCost == 0 ? NineTone.green : null,
      ),
      if (preview.packagingFee > 0)
        NineKeyValueRowData(label: 'Biaya Packing', value: formatMallRupiah(preview.packagingFee)),
      if (preview.adminFee > 0)
        NineKeyValueRowData(label: 'Biaya Layanan', value: formatMallRupiah(preview.adminFee)),
      if (preview.koinDiscount > 0) minus('Potongan N-Coins', preview.koinDiscount),
      NineKeyValueRowData(
        label: 'Total Pembayaran',
        value: formatMallRupiah(preview.grandTotal),
        valueTone: NineTone.green,
        isTotal: true,
        showDividerAbove: true,
      ),
    ];
    return NineKeyValueTable(title: 'Rincian Tagihan', rows: rows);
  }
}
