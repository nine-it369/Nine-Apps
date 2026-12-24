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
import '../../../../shared/widgets/media/nine_art.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../mall/domain/entities/mall_entities.dart';
import '../../../mall/presentation/blocs/mall_bloc.dart';
import '../../../mall/presentation/widgets/mall_shared_widgets.dart';
import '../../domain/entities/customer_order_summary_entity.dart';
import '../blocs/account_action_cubit.dart';
import '../blocs/profile_bloc.dart';
import '../blocs/profile_event.dart';
import '../blocs/profile_state.dart';
import '../widgets/account_sub_screen.dart';
import '../../../../shared/widgets/controls/filter_pill.dart';
import '../../../../shared/widgets/layout/centered_message.dart';
import '../../../../shared/widgets/layout/message_card.dart';

/// SCR-14: Mall Order History Screen (`/profile/orders`).
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  MallOrderStatus? _activeFilter;

  @override
  void initState() {
    super.initState();
    // Orders change on the backend: paid, shipped, expired.
    context.read<ProfileBloc>().add(const LoadProfileEvent());
  }

  String _filterLabel(MallOrderStatus? status) {
    if (status == null) return 'Semua';
    switch (status) {
      case MallOrderStatus.shipping:
        return 'Dalam Pengiriman';
      case MallOrderStatus.awaitingPayment:
        return 'Menunggu Bayar';
      case MallOrderStatus.completed:
        return 'Selesai';
      case MallOrderStatus.cancelled:
        return 'Dibatalkan';
    }
  }

  void _openPaymentForOrder(
    BuildContext context,
    CustomerOrderSummaryEntity order,
  ) {
    // The payment screen loads the real instructions & deadline from
    // GET /payments/:orderNumber — nothing is assumed here.
    unawaited(context.push(RouteNames.mallPaymentPath(order.orderNumber)));
  }

  void _showTrackingSheet(
    BuildContext context,
    CustomerOrderSummaryEntity order,
  ) {
    final awb = order.trackingNumber;
    if (awb == null) {
      showAccountMessage(context, 'Pesanan sedang disiapkan. Nomor resi belum terbit.');
      return;
    }
    final tracking = context.read<MallBloc>().trackMallShipmentUseCase(awb);
    unawaited(
      NineBottomSheet.show<void>(
        context: context,
        title: 'Lacak Pengiriman',
        child: FutureBuilder(
          future: tracking,
          builder: (context, snapshot) {
            final result = snapshot.data;
            if (result == null) {
              return const Padding(
                padding: EdgeInsets.all(AppSpacing.space8),
                child: Center(child: CircularProgressIndicator()),
              );
            }
            return result.fold(
              (failure) => Text(failure.message, style: AppTextStyles.bodyCompact),
              MallShipmentTable.new,
            );
          },
        ),
      ),
    );
  }

  Future<void> _cancel(BuildContext context, CustomerOrderSummaryEntity order) async {
    final cubit = context.read<AccountActionCubit>();
    final confirmed = await confirmAccountAction(
      context,
      title: 'Batalkan Pesanan?',
      message: 'Pesanan ${order.orderNumber} tidak dapat dibayar lagi setelah dibatalkan.',
      confirmLabel: 'Batalkan Pesanan',
    );
    if (confirmed) await cubit.cancelOrder(order.orderNumber);
  }

  Future<void> _confirmArrival(BuildContext context, CustomerOrderSummaryEntity order) async {
    final cubit = context.read<AccountActionCubit>();
    final confirmed = await confirmAccountAction(
      context,
      title: 'Pesanan Sudah Diterima?',
      message: 'Pastikan isi paket ${order.orderNumber} lengkap dan sesuai.',
      confirmLabel: 'Sudah Diterima',
      isDestructive: false,
    );
    if (confirmed) await cubit.confirmOrderArrival(order.id);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AccountActionCubit, AccountActionState>(
      listener: (context, state) {
        final message = state.message;
        if (message != null) showAccountMessage(context, message);
        if (state.status == AccountActionStatus.success) {
          context.read<ProfileBloc>().add(const LoadProfileEvent());
        }
      },
      child: _buildPage(context),
    );
  }

  Widget _buildPage(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            _buildFilterBar(),
            Expanded(
              child: BlocBuilder<ProfileBloc, ProfileState>(
                builder: (context, state) {
                  final filteredOrders = state.orders.where((ord) {
                    if (_activeFilter == null) return true;
                    return MallOrderStatus.fromApi(ord.status) == _activeFilter;
                  }).toList();

                  final ordersError = state.ordersErrorMessage;
                  if (state.orders.isEmpty && ordersError != null) {
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacing.screenGutter),
                      child: CenteredMessage(
                        child: NineMessageCard.error(
                          title: 'Riwayat Pesanan Belum Dapat Dimuat',
                          message: ordersError,
                          onRetry: () =>
                              context.read<ProfileBloc>().add(const LoadProfileEvent()),
                        ),
                      ),
                    );
                  }

                  if (filteredOrders.isEmpty) {
                    return Padding(
                      padding: const EdgeInsets.all(AppSpacing.screenGutter),
                      child: CenteredMessage(
                        child: NineMessageCard(
                          art: NineArt.order,
                          title: state.orders.isEmpty
                              ? 'Belum Ada Transaksi'
                              : 'Tidak Ada Pesanan pada Status Ini',
                          message: 'Pesanan suku cadang dan aksesoris Anda akan muncul di sini.',
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.screenGutter,
                      AppSpacing.space2,
                      AppSpacing.screenGutter,
                      AppSpacing.space8,
                    ),
                    itemCount: filteredOrders.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.space3),
                    itemBuilder: (context, index) =>
                        _buildOrderCard(context, filteredOrders[index]),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return NineSubScreenHeader(
      title: 'Riwayat Pesanan',
      subtitle: 'Daftar Transaksi & Status Pengiriman',
      onBack: () => unawaited(Navigator.of(context).maybePop()),
      trailing: NineSquareIconButton(
        icon: TablerIcons.file_invoice,
        tooltip: 'e-Faktur & Invoice',
        onPressed: () => unawaited(context.push(RouteNames.invoices)),
      ),
    );
  }

  Widget _buildFilterBar() {
    const filters = <MallOrderStatus?>[
      null,
      MallOrderStatus.shipping,
      MallOrderStatus.awaitingPayment,
      MallOrderStatus.completed,
      MallOrderStatus.cancelled,
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenGutter),
      child: Row(
        spacing: AppSpacing.space2,
        children: [
          for (final filter in filters)
            FilterPill(
              label: _filterLabel(filter),
              selected: _activeFilter == filter,
              onTap: () => setState(() => _activeFilter = filter),
            ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(
    BuildContext context,
    CustomerOrderSummaryEntity ord,
  ) {
    final status = MallOrderStatus.fromApi(ord.status);
    final meta = mallOrderStatusMeta(status);

    return NineCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  ord.orderNumber,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: NineStatusPill(label: meta.label, tone: meta.tone),
              ),
            ],
          ),
          const Divider(
            height: AppSpacing.space4,
            color: AppColors.borderSubtle,
          ),
          Row(
            children: [
              const NineIconBox(
                icon: Icon(TablerIcons.package),
              ),
              const SizedBox(width: AppSpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      ord.itemName ?? '${ord.itemsCount} Produk',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium,
                    ),
                    if (ord.courier != null)
                      Text(
                        '${ord.courier}${ord.trackingNumber != null ? ' • ${ord.trackingNumber}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption,
                      ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatMallRupiah(ord.totalAmount),
                    style: AppTextStyles.tabularMedium,
                  ),
                  Text('${ord.itemsCount} Item', style: AppTextStyles.caption),
                ],
              ),
            ],
          ),
          const Divider(
            height: AppSpacing.space4,
            color: AppColors.borderSubtle,
          ),
          _buildOrderActionFooter(context, ord, status),
        ],
      ),
    );
  }

  Widget _buildOrderActionFooter(
    BuildContext context,
    CustomerOrderSummaryEntity ord,
    MallOrderStatus status,
  ) {
    switch (status) {
      case MallOrderStatus.awaitingPayment:
        return Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton(
              style: TextButton.styleFrom(foregroundColor: AppColors.dangerText),
              onPressed: () => unawaited(_cancel(context, ord)),
              child: const Text('Batalkan'),
            ),
            NineButton.obsidian(
              text: 'Bayar Sekarang',
              size: NineSize.sm,
              onPressed: () => _openPaymentForOrder(context, ord),
            ),
          ],
        );
      case MallOrderStatus.shipping:
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Paket dalam perjalanan menuju alamat',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption,
              ),
            ),
            const SizedBox(width: AppSpacing.space2),
            NineButton.obsidian(
              text: 'Lacak Resi',
              size: NineSize.sm,
              onPressed: () => _showTrackingSheet(context, ord),
            ),
          ],
        );
      case MallOrderStatus.completed when ord.status == 'delivered':
        return Row(
          children: [
            Expanded(
              child: Text(
                'Paket telah sampai di alamat',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption,
              ),
            ),
            const SizedBox(width: AppSpacing.space2),
            NineButton.obsidian(
              text: 'Pesanan Diterima',
              size: NineSize.sm,
              onPressed: () => unawaited(_confirmArrival(context, ord)),
            ),
          ],
        );
      case MallOrderStatus.completed:
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Garansi Resmi Aktif 12 Bulan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.successText,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.space2),
            NineButton(
              text: 'E-Warranty',
              size: NineSize.sm,
              variant: NineButtonVariant.secondary,
              onPressed: () => unawaited(context.push(RouteNames.eWarranty)),
            ),
          ],
        );
      case MallOrderStatus.cancelled:
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Pesanan dibatalkan / melewati batas bayar',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption,
              ),
            ),
            const SizedBox(width: AppSpacing.space2),
            NineButton.obsidian(
              text: 'Beli Ulang',
              size: NineSize.sm,
              onPressed: () => context.go(RouteNames.mall),
            ),
          ],
        );
    }
  }
}
