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
import '../../../mall/domain/entities/mall_entities.dart';
import '../../../mall/presentation/widgets/mall_shared_widgets.dart';
import '../../domain/entities/customer_order_summary_entity.dart';
import '../blocs/profile_bloc.dart';
import '../blocs/profile_event.dart';
import '../blocs/profile_state.dart';

/// SCR-14: Mall Order History Screen (`/profile/orders`).
class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  MallOrderStatus? _activeFilter;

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
    unawaited(
      NineBottomSheet.show<void>(
        context: context,
        title: 'Lacak Pengiriman',
        child: NineKeyValueTable(
          rows: [
            NineKeyValueRowData(label: 'Nomor Pesanan', value: order.orderNumber),
            NineKeyValueRowData(
              label: 'Ekspedisi',
              value: order.courier ?? 'Ekspedisi Resmi Nine',
            ),
            NineKeyValueRowData(
              label: 'Nomor Resi',
              value: order.trackingNumber?.isNotEmpty ?? false
                  ? order.trackingNumber!
                  : 'Menunggu input resi gudang',
            ),
            const NineKeyValueRowData(
              label: 'Status',
              value: 'Dalam Pengiriman',
              valueTone: NineTone.info,
            ),
          ],
        ),
      ),
    );
  }

  void _showWarrantySheet(
    BuildContext context,
    CustomerOrderSummaryEntity order,
  ) {
    unawaited(
      NineBottomSheet.show<void>(
        context: context,
        title: 'E-Warranty Nine AutoSeries',
        child: NineKeyValueTable(
          rows: [
            NineKeyValueRowData(label: 'Nomor Invoice', value: order.orderNumber),
            NineKeyValueRowData(
              label: 'Jumlah Produk',
              value: '${order.itemsCount} Unit',
            ),
            const NineKeyValueRowData(
              label: 'Status Garansi',
              value: 'Aktif Nasional 12 Bulan',
              valueTone: NineTone.green,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                      child: Center(
                        child: NineErrorState(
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
                      child: Center(
                        child: NineEmptyState(
                          title: state.orders.isEmpty
                              ? 'Belum ada transaksi di Nine Mall'
                              : 'Tidak ada pesanan pada status ini',
                          description:
                              'Pesanan suku cadang dan aksesoris Anda akan muncul di sini.',
                          icon: const NineIconBox(
                            icon: Icon(TablerIcons.package_off),
                            size: NineSize.xl,
                          ),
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
                Text('Riwayat Pesanan Mall', style: AppTextStyles.titleMedium),
                Text(
                  'Daftar Transaksi & Status Pengiriman',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
        ],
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
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenGutter,
        vertical: AppSpacing.space2,
      ),
      child: Row(
        children: filters.map((filter) {
          final isSelected = _activeFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: AppSpacing.space2),
            child: NineSpringTap(
              onTap: () => setState(() => _activeFilter = filter),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.space3,
                  vertical: AppSpacing.space2,
                ),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.obsidian
                      : AppColors.surfaceSubtle,
                  borderRadius: AppRadius.pillRadius,
                ),
                child: Text(
                  _filterLabel(filter),
                  style: AppTextStyles.labelSmall.copyWith(
                    color: isSelected
                        ? AppColors.textInverse
                        : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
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
                      '${ord.itemsCount} Produk Suku Cadang & Aksesoris',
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
              Text(
                formatMallRupiah(ord.totalAmount),
                style: AppTextStyles.tabularMedium,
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
        return Row(
          children: [
            Expanded(
              child: Text(
                'Menunggu pembayaran',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.caption,
              ),
            ),
            const SizedBox(width: AppSpacing.space2),
            NineButton(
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
            NineButton(
              text: 'Lacak Resi',
              size: NineSize.sm,
              onPressed: () => _showTrackingSheet(context, ord),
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
              onPressed: () => _showWarrantySheet(context, ord),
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
            NineButton(
              text: 'Beli Ulang',
              size: NineSize.sm,
              onPressed: () => context.go(RouteNames.mall),
            ),
          ],
        );
    }
  }
}
