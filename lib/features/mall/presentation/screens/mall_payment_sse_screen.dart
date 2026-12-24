import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/external_launcher.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/mall_entities.dart';
import '../blocs/mall_payment_bloc.dart';
import '../widgets/mall_shared_widgets.dart';
import '../../../../shared/widgets/layout/message_card.dart';

/// SCR-13: Mall Payment QRIS / VA Real-Time SSE Screen (`/mall/payment/:orderId`).
class MallPaymentSseScreen extends StatelessWidget {
  const MallPaymentSseScreen({super.key});

  void _copyCode(BuildContext context, String value, String label) {
    unawaited(Clipboard.setData(ClipboardData(text: value)));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label disalin ke clipboard.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<MallPaymentBloc, MallPaymentState>(
      listenWhen: (prev, curr) =>
          prev.errorMessage != curr.errorMessage || prev.status != curr.status,
      listener: (context, state) {
        if (state.status == MallPaymentStatus.paid) {
          unawaited(HapticFeedback.successNotification());
        }
        if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage!)),
          );
        }
      },
      builder: (context, state) {
        final session = state.session;
        final statusMeta = mallPaymentStatusMeta(state.status);

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SafeArea(
            child: Column(
              children: [
                NineSubScreenHeader(
                  title: 'Pembayaran Pesanan',
                  subtitle: 'Selesaikan pembayaran sebelum batas waktu',
                  onBack: () => unawaited(Navigator.of(context).maybePop()),
                ),
                Expanded(
                  child: state.loadStatus == MallPaymentLoadStatus.loading
                      ? const NineScreenLoading(message: 'Memuat instruksi pembayaran...')
                      : session == null
                      ? Padding(
                          padding: const EdgeInsets.all(AppSpacing.screenGutter),
                          child: NineMessageCard.error(
                            title: 'Instruksi Pembayaran Belum Tersedia',
                            message: state.errorMessage ??
                                'Silakan coba lagi atau bayar dari Riwayat Pesanan.',
                            onRetry: () => context
                                .read<MallPaymentBloc>()
                                .add(StartMallPaymentWatchEvent(state.orderNumber)),
                          ),
                        )
                      : SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.screenGutter,
                            AppSpacing.space2,
                            AppSpacing.screenGutter,
                            AppSpacing.space8,
                          ),
                          child: Column(
                            children: [
                              _buildOrderSummaryCard(
                                context,
                                session: session,
                                statusMeta: statusMeta,
                                isLiveUpdating: state.isLiveUpdating,
                              ),
                              const SizedBox(height: AppSpacing.space4),
                              if (state.status == MallPaymentStatus.paid)
                                _buildPaidCard(context, session)
                              else if (state.status == MallPaymentStatus.waiting)
                                _buildInstructionCard(context, session, state)
                              else
                                NineAlert(
                                  tone: NineTone.danger,
                                  title: state.status == MallPaymentStatus.expired
                                      ? 'Batas waktu pembayaran habis'
                                      : 'Pembayaran dibatalkan atau gagal',
                                  description:
                                      'Buat ulang pembayaran dari Riwayat Pesanan bila pesanan masih aktif.',
                                ),
                            ],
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

  Widget _buildOrderSummaryCard(
    BuildContext context, {
    required MallPaymentSessionEntity session,
    required ({String label, NineTone tone}) statusMeta,
    required bool isLiveUpdating,
  }) {
    return BentoCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Nomor pesanan', style: AppTextStyles.microHeader),
                    const SizedBox(height: AppSpacing.space1),
                    Text(
                      session.orderNumber,
                      style: AppTextStyles.mono.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: NineStatusPill(
                  label: statusMeta.label,
                  tone: statusMeta.tone,
                ),
              ),
            ],
          ),
          const Divider(
            height: AppSpacing.space6,
            color: AppColors.borderSubtle,
          ),
          Text('Total tagihan', style: AppTextStyles.microHeader),
          const SizedBox(height: AppSpacing.space1),
          Text(
            formatMallRupiah(session.amount),
            style: AppTextStyles.monoLarge.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.space1),
          Text(
            isLiveUpdating
                ? 'Status diperbarui otomatis secara real-time'
                : 'Ketuk "Cek Status Pembayaran" untuk memperbarui',
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }

  /// Shows exactly what the backend returned: the Midtrans QRIS image, a VA
  /// number, a payment code or its payment page. Nothing is generated client-side.
  Widget _buildInstructionCard(
    BuildContext context,
    MallPaymentSessionEntity session,
    MallPaymentState state,
  ) {
    final qrUrl = session.qrImageUrl;
    final code = session.vaNumber ?? session.paymentCode;
    final copyLabel = session.vaNumber != null ? 'Nomor Virtual Account' : 'Kode Pembayaran';
    final expiresAt = session.expiresAt;
    final paymentPage = session.paymentPage;

    final actions = Column(
      children: [
        if (expiresAt != null)
          FittedBox(
            fit: BoxFit.scaleDown,
            child: NineCountdownTimer(
              duration: session.remainingAt(DateTime.now()),
              prefixLabel: 'Batas bayar',
              showHours: true,
              onExpired: () =>
                  context.read<MallPaymentBloc>().add(const MallPaymentExpiredEvent()),
            ),
          ),
        const SizedBox(height: AppSpacing.space4),
        if (qrUrl == null && code == null && paymentPage != null) ...[
          NinePillButton(
            label: 'Bayar Sekarang',
            leading: TablerIcons.external_link,
            onPressed: () => unawaited(openExternally(
              context,
              paymentPage,
              failure: 'Halaman pembayaran tidak dapat dibuka. Silakan coba lagi.',
            )),
          ),
          const SizedBox(height: AppSpacing.space2),
        ],
        NinePillButton(
          label: 'Cek Status Pembayaran',
          secondary: qrUrl == null && code == null,
          isLoading: state.isCheckingStatus,
          leading: TablerIcons.refresh,
          onPressed: () =>
              context.read<MallPaymentBloc>().add(const CheckMallPaymentStatusEvent()),
        ),
        if (code != null) ...[
          const SizedBox(height: AppSpacing.space2),
          NinePillButton(
            label: 'Salin $copyLabel',
            secondary: true,
            leading: TablerIcons.copy,
            onPressed: () => _copyCode(context, code, copyLabel),
          ),
        ],
      ],
    );

    if (qrUrl != null) {
      return NineDynamicQrCard(
        title: 'QRIS',
        subtitle: 'Pindai dengan aplikasi bank atau e-wallet Anda',
        codeLabel: session.orderNumber,
        qrChild: SizedBox(
          width: 200,
          height: 200,
          child: Image.network(
            qrUrl,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Center(
              child: Icon(TablerIcons.qrcode_off, size: 48, color: AppColors.textMuted),
            ),
          ),
        ),
        footerAction: actions,
      );
    }

    if (code == null) {
      return BentoCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Selesaikan di halaman Midtrans', style: AppTextStyles.titleMedium),
            const SizedBox(height: AppSpacing.space1),
            Text(
              'Halaman pembayaran aman akan terbuka di browser. '
              'Setelah membayar, kembali ke sini untuk melihat statusnya.',
              style: AppTextStyles.bodyCompact,
            ),
            actions,
          ],
        ),
      );
    }

    return BentoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(copyLabel, style: AppTextStyles.microHeader),
          if (session.vaBank != null)
            Text(session.vaBank!.toUpperCase(), style: AppTextStyles.labelMedium),
          const SizedBox(height: AppSpacing.space2),
          SelectableText(
            code,
            style: AppTextStyles.monoLarge.copyWith(color: AppColors.textPrimary),
          ),
          const SizedBox(height: AppSpacing.space4),
          actions,
        ],
      ),
    );
  }

  Widget _buildPaidCard(
    BuildContext context,
    MallPaymentSessionEntity session,
  ) {
    return BentoCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const NineIconBox(
            icon: Icon(TablerIcons.circle_check),
            size: NineSize.lg,
          ),
          const SizedBox(height: AppSpacing.space4),
          Text(
            'Pembayaran Terverifikasi!',
            style: AppTextStyles.h3,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.space2),
          Text(
            'Pesanan ${session.orderNumber} telah lunas dan sedang disiapkan oleh gudang Nine Mall.',
            style: AppTextStyles.bodyCompact,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.space5),
          NinePillButton(
            label: 'Lihat Riwayat Pesanan',
            onPressed: () => unawaited(context.push(RouteNames.orderHistory)),
          ),
        ],
      ),
    );
  }
}
