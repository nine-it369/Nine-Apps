import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../profile/domain/entities/customer_address_entity.dart';
import '../../../profile/presentation/blocs/profile_bloc.dart';
import '../../../profile/presentation/blocs/profile_event.dart';
import '../../../profile/presentation/blocs/profile_state.dart';
import '../../domain/entities/mall_entities.dart';
import '../blocs/mall_bloc.dart';
import '../blocs/mall_checkout_bloc.dart';
import '../blocs/mall_event.dart';
import '../widgets/mall_shared_widgets.dart';
import '../../../../shared/widgets/media/nine_network_image.dart';
import 'mall_cart_screen.dart' show MallKoinCard;
import '../../../../shared/widgets/layout/message_card.dart';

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
    final checkout = context.read<MallCheckoutBloc>();
    // A new address restarts the checkout; keep the N-Coins choice made here.
    final isFirst = checkout.state.status == MallCheckoutStatus.initial;
    checkout.add(
          StartMallCheckoutEvent(
            items: mall.selectedCartItems,
            addressId: _primaryAddress(profile)?.id,
            warehouseId: mall.selectedWarehouse?.id,
            availableKoin: profile.user.nineKoinBalance,
            useKoin: isFirst ? mall.useKoin : checkout.state.useKoin,
          ),
        );
  }

  void _onCheckoutChanged(BuildContext context, MallCheckoutState state) {
    final session = state.paymentSession;
    if (state.status == MallCheckoutStatus.paymentReady && session != null) {
      context.read<MallBloc>().add(const MallOrderPlacedEvent());
      context.read<ProfileBloc>().add(const LoadProfileEvent());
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
    return BlocListener<ProfileBloc, ProfileState>(
      listenWhen: (prev, curr) => !listEquals(prev.addresses, curr.addresses),
      listener: (_, _) => _start(),
      child: BlocConsumer<MallCheckoutBloc, MallCheckoutState>(
        listenWhen: (prev, curr) =>
            prev.status != curr.status || prev.errorMessage != curr.errorMessage,
        listener: _onCheckoutChanged,
        builder: (context, checkout) {
          final address = _primaryAddress(context.watch<ProfileBloc>().state);
          final bloc = context.read<MallCheckoutBloc>();
          const gap = SizedBox(height: 16);
          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: SafeArea(
              child: Column(
                children: [
                  NineSubScreenHeader(
                    title: 'Checkout Pengiriman',
                    subtitle: 'Konfirmasi alamat, kurir & tagihan pesanan',
                    onBack: () => unawaited(Navigator.of(context).maybePop()),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _WarehouseCard(items: checkout.items),
                          gap,
                          _AddressCard(address: address),
                          gap,
                          _ItemsCard(items: checkout.items),
                          if (checkout.status == MallCheckoutStatus.loading)
                            const Padding(
                              padding: EdgeInsets.all(28),
                              child: Center(
                                child: CircularProgressIndicator(color: AppColors.primary),
                              ),
                            ),
                          if (checkout.status == MallCheckoutStatus.error) ...[
                            gap,
                            NineMessageCard(
                              icon: TablerIcons.cloud_off,
                              title: 'Checkout Belum Bisa Diproses',
                              message: checkout.errorMessage ?? 'Silakan coba lagi.',
                              onAction: _start,
                            ),
                          ],
                          if (checkout.preview != null) ...[
                            for (final issue in checkout.preview!.stockIssues) ...[
                              gap,
                              _IssueNote(issue),
                            ],
                            gap,
                            _ShippingCard(checkout: checkout),
                            gap,
                            _PaymentMethodCard(checkout: checkout),
                            gap,
                            _VoucherCard(checkout: checkout),
                            if (checkout.availableKoin > 0) ...[
                              gap,
                              MallKoinCard(
                                balance: checkout.availableKoin,
                                enabled: checkout.useKoin,
                                hint: checkout.preview!.koinDiscount > 0
                                    ? 'Hemat ${formatMallRupiah(checkout.preview!.koinDiscount)}'
                                    : null,
                                onChanged: (enabled) => bloc.add(ToggleMallKoinEvent(enabled)),
                              ),
                            ],
                            gap,
                            _BillCard(checkout: checkout),
                          ],
                        ],
                      ),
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
}

Text _heading(String text) => Text(
      text,
      style: AppTextStyles.bodySmall.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: 0.6,
        color: AppColors.ink,
      ),
    );

class _LinkButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _LinkButton(this.label, {required this.onTap});

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: onTap,
        child: Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.limeText,
          ),
        ),
      );
}

class _IssueNote extends StatelessWidget {
  final String text;

  const _IssueNote(this.text);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.errorSurface,
          borderRadius: AppRadius.mdRadius,
        ),
        child: Row(
          children: [
            const Icon(TablerIcons.alert_circle, size: 16, color: AppColors.dangerText),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.dangerText),
              ),
            ),
          ],
        ),
      );
}

class _WarehouseCard extends StatelessWidget {
  final List<CartItemEntity> items;

  const _WarehouseCard({required this.items});

  @override
  Widget build(BuildContext context) {
    final active = context.select<MallBloc, String?>((b) => b.state.selectedWarehouse?.name);
    return BentoCard(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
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
            child: const Icon(TablerIcons.building_warehouse, size: 16, color: AppColors.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Dikirim dari',
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  active ?? (items.isEmpty ? '-' : items.first.warehouseName),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          // The warehouse decides the stock, so it is changed in the cart.
          _LinkButton('Ubah', onTap: () => unawaited(Navigator.of(context).maybePop())),
        ],
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  final CustomerAddressEntity? address;

  const _AddressCard({required this.address});

  @override
  Widget build(BuildContext context) {
    final address = this.address;
    final muted = AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary, height: 1.5);
    return BentoCard(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(TablerIcons.map_pin, size: 15, color: AppColors.ink),
              const SizedBox(width: 8),
              Expanded(child: _heading('Alamat Pengiriman')),
              _LinkButton(
                address == null ? 'Tambah' : 'Ubah',
                onTap: () => unawaited(context.push(RouteNames.savedAddresses)),
              ),
            ],
          ),
          const Divider(height: 1, endIndent: 10, color: AppColors.borderSubtle),
          const SizedBox(height: 12),
          if (address == null)
            Text(
              'Tambahkan alamat pengiriman terlebih dahulu untuk menghitung ongkos kirim.',
              style: muted,
            )
          else ...[
            Text(
              '${address.recipientName} (${address.phone})',
              style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 2),
            Text(
              [
                address.fullAddress,
                [address.city, address.postalCode].whereType<String>().join(' ').trim(),
              ].where((part) => part.isNotEmpty).join(', '),
              style: muted,
            ),
          ],
        ],
      ),
    );
  }
}

class _ItemsCard extends StatelessWidget {
  final List<CartItemEntity> items;

  const _ItemsCard({required this.items});

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading('Produk yang Dibeli (${items.length})'),
          for (final item in items) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        [
                          if (item.variantLabel.isNotEmpty) item.variantLabel,
                          '${item.quantity} x ${formatMallRupiah(item.unitPrice)}',
                        ].join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(formatMallRupiah(item.subtotal), style: AppTextStyles.tabularSmall),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Selectable row: lime border when chosen, slate otherwise.
class _ChoiceTile extends StatelessWidget {
  final IconData? icon;
  final String title;
  final String subtitle;
  final String? trailing;
  final Color? trailingColor;
  final bool selected;
  final VoidCallback onTap;

  const _ChoiceTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.icon,
    this.trailing,
    this.trailingColor,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Semantics(
          button: true,
          selected: selected,
          child: Material(
            color: AppColors.surface,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.mdRadius,
              side: BorderSide(
                color: selected ? AppColors.primary : AppColors.borderSubtle,
                width: selected ? 2 : 1,
              ),
            ),
            child: InkWell(
              onTap: onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 18, color: AppColors.ink),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                          ),
                          if (subtitle.isNotEmpty)
                            Text(
                              subtitle,
                              style: AppTextStyles.caption.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (trailing != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        trailing!,
                        style: AppTextStyles.labelMedium.copyWith(
                          fontWeight: FontWeight.w700,
                          color: trailingColor ?? AppColors.ink,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}

class _ShippingCard extends StatelessWidget {
  final MallCheckoutState checkout;

  const _ShippingCard({required this.checkout});

  @override
  Widget build(BuildContext context) {
    final preview = checkout.preview!;
    final options = preview.shippingOptions.isNotEmpty
        ? preview.shippingOptions
        : [?preview.selectedShipping];
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading('Metode Pengiriman'),
          if (options.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Belum ada kurir yang melayani alamat ini.',
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
            ),
          ],
          for (final option in options)
            _ChoiceTile(
              title: '${option.courierName} ${option.serviceType}'.trim(),
              subtitle: option.etd.isEmpty ? '' : 'Estimasi ${option.etd}',
              trailing: option.cost == 0 ? 'Gratis' : formatMallRupiah(option.cost),
              trailingColor: option.cost == 0 ? AppColors.successText : null,
              selected: option.sameService(checkout.selectedShipping),
              onTap: () => context.read<MallCheckoutBloc>().add(SelectMallShippingEvent(option)),
            ),
        ],
      ),
    );
  }
}

class _PaymentMethodCard extends StatelessWidget {
  final MallCheckoutState checkout;

  const _PaymentMethodCard({required this.checkout});

  @override
  Widget build(BuildContext context) => BentoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _heading('Metode Pembayaran'),
            for (final method in checkout.paymentMethods)
              _ChoiceTile(
                icon: method.isQris ? TablerIcons.qrcode : TablerIcons.building_bank,
                title: method.name,
                // The backend repeats the name for methods without a description.
                subtitle: method.isQris && method.description == method.name
                    ? 'Semua bank & e-wallet, terkonfirmasi otomatis'
                    : method.description,
                selected: checkout.selectedPaymentSlug == method.slug,
                onTap: () => context
                    .read<MallCheckoutBloc>()
                    .add(SelectMallPaymentMethodEvent(method.slug)),
              ),
          ],
        ),
      );
}

class _VoucherCard extends StatefulWidget {
  final MallCheckoutState checkout;

  const _VoucherCard({required this.checkout});

  @override
  State<_VoucherCard> createState() => _VoucherCardState();
}

class _VoucherCardState extends State<_VoucherCard> {
  String _code = '';

  void _apply() {
    final code = _code.trim().toUpperCase();
    if (code.isEmpty) return;
    FocusScope.of(context).unfocus();
    final isShipping = context
        .read<MallBloc>()
        .state
        .vouchers
        .any((v) => v.code.toUpperCase() == code && v.isShipping);
    context
        .read<MallCheckoutBloc>()
        .add(ApplyMallVoucherEvent(MallAppliedVoucher(code, isShipping: isShipping)));
    setState(() => _code = '');
  }

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _heading('Voucher Belanja'),
          const SizedBox(height: 12),
          for (final applied in widget.checkout.vouchers) ...[
            Row(
              children: [
                const Icon(TablerIcons.ticket, size: 18, color: AppColors.successText),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    applied.isShipping ? '${applied.code} (Ongkir)' : applied.code,
                    style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                _LinkButton(
                  'Lepas',
                  onTap: () =>
                      context.read<MallCheckoutBloc>().add(RemoveMallVoucherEvent(applied)),
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          if (widget.checkout.vouchers.length < 2)
            Row(
              children: [
                Expanded(
                  child: NineFormField(
                    value: _code,
                    hint: 'Masukkan kode voucher',
                    semanticLabel: 'Kode voucher',
                    textCapitalization: TextCapitalization.characters,
                    onChanged: (value) => _code = value,
                    onSubmitted: (_) => _apply(),
                  ),
                ),
                const SizedBox(width: 8),
                NinePillButton(
                  compact: true,
                  label: 'Pakai',
                  height: 44,
                  onPressed: widget.checkout.isPreviewing ? null : _apply,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _BillCard extends StatelessWidget {
  final MallCheckoutState checkout;

  const _BillCard({required this.checkout});

  @override
  Widget build(BuildContext context) {
    final preview = checkout.preview!;
    final courier = checkout.selectedShipping?.courierName ?? '';
    final paymentIssue = checkout.exceedsQrisLimit
        ? 'QRIS hanya untuk transaksi hingga Rp 10.000.000. Pilih metode pembayaran lain.'
        : preview.grandTotal < MallOrderPreviewEntity.minPayable
            ? 'Total pembayaran minimal Rp 1.000.'
            : null;
    Widget row(String label, int amount, {bool minus = false}) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: MallAmountRow(
            label: label,
            value: minus
                ? '-${formatMallRupiah(amount)}'
                : (amount == 0 ? 'Gratis' : formatMallRupiah(amount)),
            valueColor: minus || amount == 0 ? AppColors.successText : null,
          ),
        );
    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row('Subtotal Produk:', preview.subtotal),
          if (preview.productDiscount > 0)
            row('Diskon Produk:', preview.productDiscount, minus: true),
          row(courier.isEmpty ? 'Ongkos Kirim:' : 'Ongkos Kirim ($courier):', preview.shippingCost),
          if (preview.packagingFee > 0) row('Biaya Packing:', preview.packagingFee),
          if (preview.adminFee > 0) row('Biaya Layanan:', preview.adminFee),
          if (preview.koinDiscount > 0)
            row('N-Coins Digunakan:', preview.koinDiscount, minus: true),
          const Divider(height: 12, color: AppColors.borderSubtle),
          const SizedBox(height: 4),
          MallAmountRow(
            label: 'Total Pembayaran:',
            value: formatMallRupiah(preview.grandTotal),
            isTotal: true,
          ),
          if (paymentIssue != null) ...[
            const SizedBox(height: 8),
            Text(
              paymentIssue,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.dangerText),
            ),
          ],
          const SizedBox(height: 16),
          NinePillButton(
            label: 'Bayar Sekarang',
            trailing: TablerIcons.arrow_right,
            isLoading:
                checkout.status == MallCheckoutStatus.submitting || checkout.isPreviewing,
            onPressed: checkout.canSubmit
                ? () => context.read<MallCheckoutBloc>().add(const SubmitMallCheckoutEvent())
                : null,
          ),
        ],
      ),
    );
  }
}
