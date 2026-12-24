import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/whatsapp_launcher.dart';
import '../../../../shared/widgets/media/nine_art.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../mall/domain/entities/mall_entities.dart';
import '../../../mall/presentation/widgets/mall_shared_widgets.dart';
import '../../domain/entities/customer_order_summary_entity.dart';
import '../blocs/profile_bloc.dart';
import '../blocs/profile_event.dart';
import '../blocs/profile_state.dart';
import '../widgets/account_sub_screen.dart';
import '../../../../shared/widgets/layout/message_card.dart';

/// SCR-26E: e-Faktur & Invoice, listing the paid Nine Mall orders.
class InvoicesScreen extends StatelessWidget {
  const InvoicesScreen({super.key});

  static bool _isPaid(CustomerOrderSummaryEntity order) =>
      switch (MallOrderStatus.fromApi(order.status)) {
        MallOrderStatus.shipping || MallOrderStatus.completed => true,
        MallOrderStatus.awaitingPayment || MallOrderStatus.cancelled => false,
      };

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileBloc, ProfileState>(
      builder: (context, state) {
        final invoices = state.orders.where(_isPaid).toList();
        final error = state.ordersErrorMessage;
        return AccountSubScreen(
          title: 'e-Faktur & Invoice',
          subtitle: 'Arsip faktur pajak & bukti transaksi resmi',
          children: [
            if (invoices.isEmpty)
              error != null
                  ? NineMessageCard(
                      icon: TablerIcons.cloud_off,
                      title: 'Invoice Belum Dapat Dimuat',
                      message: error,
                      onAction: () =>
                          context.read<ProfileBloc>().add(const LoadProfileEvent()),
                    )
                  : const NineMessageCard(
                      art: NineArt.spk,
                      title: 'Belum Ada Invoice',
                      message: 'Invoice muncul di sini setelah pesanan dibayar.',
                    )
            else
              BentoCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    for (final (index, order) in invoices.indexed) ...[
                      if (index > 0) const Divider(height: 1, color: AppColors.borderSubtle),
                      _InvoiceRow(order),
                    ],
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

class _InvoiceRow extends StatelessWidget {
  final CustomerOrderSummaryEntity order;

  const _InvoiceRow(this.order);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '#${order.orderNumber}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono
                      .copyWith(fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  '${order.itemName ?? '${order.itemsCount} Produk'} • '
                  '${formatMallRupiah(order.totalAmount)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          NinePillButton(
            compact: true,
            label: 'Minta PDF',
            leading: TablerIcons.download,
            height: 36,
            onPressed: () => unawaited(
              WhatsappLauncher.openCare(
                context,
                message: 'Halo Nine, saya ingin menerima invoice PDF '
                    'untuk pesanan ${order.orderNumber}.',
              ),
            ),
          ),
        ],
      ),
    );
  }
}
