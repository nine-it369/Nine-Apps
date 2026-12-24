import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../garage/domain/entities/voucher_entity.dart';
import '../../../mall/presentation/widgets/mall_shared_widgets.dart';
import '../blocs/account_action_cubit.dart';
import '../blocs/profile_bloc.dart';
import '../blocs/profile_event.dart';
import '../blocs/profile_state.dart';
import '../widgets/account_sub_screen.dart';

/// SCR-26C: Voucher & Kupon Saya.
class VouchersScreen extends StatelessWidget {
  const VouchersScreen({super.key});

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
      child: BlocBuilder<ProfileBloc, ProfileState>(
        builder: (context, state) {
          final vouchers = state.vouchers.where((voucher) => voucher.isActive).toList();
          return AccountSubScreen(
            title: 'Voucher & Kupon Saya',
            subtitle: '${vouchers.length} Kupon aktif siap digunakan',
            children: [
              const _RedeemCard(),
              const SizedBox(height: 18),
              AccountSectionTitle(
                'Kupon Aktif',
                trailing: NineTinyPill('${vouchers.length} Kupon'),
              ),
              if (vouchers.isEmpty)
                const MallMessageCard(
                  icon: TablerIcons.ticket_off,
                  title: 'Belum Ada Kupon Aktif',
                  message: 'Tukarkan kode promo di atas, atau tunggu promo berikutnya.',
                ),
              for (final voucher in vouchers) ...[
                _VoucherTicket(voucher: voucher),
                const SizedBox(height: 10),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _RedeemCard extends StatefulWidget {
  const _RedeemCard();

  @override
  State<_RedeemCard> createState() => _RedeemCardState();
}

class _RedeemCardState extends State<_RedeemCard> {
  String _code = '';

  void _redeem() {
    // Codes are matched exactly by the backend, so keep the typed case.
    final code = _code.trim();
    if (code.isEmpty) {
      showAccountMessage(context, 'Masukkan kode promo terlebih dahulu.');
      return;
    }
    FocusScope.of(context).unfocus();
    unawaited(context.read<AccountActionCubit>().claimVoucher(code));
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = context.select((AccountActionCubit cubit) => cubit.state.isBusy);
    return BentoCard(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppRadius.mdRadius,
                ),
                child: const Icon(TablerIcons.ticket, size: 16, color: AppColors.ink),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Punya Kode Promo / Kupon?',
                      style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Klaim voucher servis di bengkel Nine',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: NineFormField(
                  value: _code,
                  hint: 'Masukkan kode promo',
                  style: AppTextStyles.mono.copyWith(color: AppColors.ink),
                  textInputAction: TextInputAction.done,
                  onChanged: (value) => _code = value,
                  onSubmitted: (_) => _redeem(),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 108,
                child: NinePillButton(
                  label: 'Tukarkan',
                  height: 44,
                  isLoading: isBusy,
                  onPressed: _redeem,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VoucherTicket extends StatelessWidget {
  static const _stubWidth = 78.0;

  final VoucherEntity voucher;

  const _VoucherTicket({required this.voucher});

  /// Motorcycle and car discounts can differ; the ticket shows the highest.
  num get _amount => max(voucher.discountMotorcycle, voucher.discountCar);

  String get _amountLabel {
    if (voucher.discountType == 'percentage') return '${_amount.round()}%';
    if (_amount >= 1000 && _amount % 1000 == 0) return 'Rp ${_amount ~/ 1000}rb';
    return formatMallRupiah(_amount);
  }

  bool get _differs => voucher.discountMotorcycle != voucher.discountCar;

  String get _targetLabel => switch (voucher.targetType) {
        'package' => 'Paket',
        'service' => 'Servis',
        'variant' => 'Produk',
        _ => 'Bengkel',
      };

  void _showTerms(BuildContext context) {
    String discount(num value) => voucher.discountType == 'percentage'
        ? '${value.round()}%'
        : formatMallRupiah(value);
    final until = voucher.validUntil;
    unawaited(
      NineBottomSheet.show<void>(
        context: context,
        title: voucher.name,
        description: 'Syarat & Ketentuan',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NineKeyValueTable(
              rows: [
                NineKeyValueRowData(label: 'Kode', value: voucher.code),
                NineKeyValueRowData(
                  label: 'Diskon Motor',
                  value: discount(voucher.discountMotorcycle),
                ),
                NineKeyValueRowData(
                  label: 'Diskon Mobil',
                  value: discount(voucher.discountCar),
                ),
                if (voucher.minPurchase > 0)
                  NineKeyValueRowData(
                    label: 'Minimal Transaksi',
                    value: formatMallRupiah(voucher.minPurchase),
                  ),
                if (until != null)
                  NineKeyValueRowData(
                    label: 'Berlaku s/d',
                    value: formatAccountDate(until),
                  ),
              ],
            ),
            if (voucher.description.trim().isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                voucher.description.trim(),
                style: AppTextStyles.bodyCompact.copyWith(color: AppColors.textSecondary),
              ),
            ],
            const SizedBox(height: 16),
            NinePillButton(
              label: 'Salin Kode',
              leading: TablerIcons.copy,
              onPressed: () {
                unawaited(Clipboard.setData(ClipboardData(text: voucher.code)));
                Navigator.of(context).pop();
                showAccountMessage(context, 'Kode ${voucher.code} disalin.');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final until = voucher.validUntil;
    final summary = voucher.minPurchase > 0
        ? 'Minimal transaksi ${formatMallRupiah(voucher.minPurchase)}'
        : 'Tanpa minimal transaksi';
    return BentoCard(
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: _stubWidth,
                  color: AppColors.surfaceSubtle,
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(_amountLabel, style: AppTextStyles.tabularLarge),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          _differs ? 'MAKSIMAL' : 'POTONGAN',
                          style: AppTextStyles.microHeader
                              .copyWith(color: AppColors.textSecondary),
                        ),
                      ),
                      if (until != null) ...[
                        const SizedBox(height: 4),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            's/d ${formatAccountDate(until, withYear: false)}',
                            style: AppTextStyles.caption
                                .copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 6, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                voucher.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelMedium
                                    .copyWith(fontWeight: FontWeight.w800),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Syarat & Ketentuan',
                              visualDensity: VisualDensity.compact,
                              onPressed: () => _showTerms(context),
                              icon: const Icon(
                                TablerIcons.info_circle,
                                size: 16,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          summary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption
                              .copyWith(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            NineTinyPill(
                              _targetLabel,
                              foreground: AppColors.textSecondary,
                            ),
                            const Spacer(),
                            FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: AppColors.ink,
                                minimumSize: const Size(0, 32),
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                shape: RoundedRectangleBorder(
                                  borderRadius: AppRadius.smRadius,
                                ),
                              ),
                              onPressed: () => unawaited(context.push(RouteNames.garage)),
                              child: Text('Gunakan', style: AppTextStyles.tabularSmall),
                            ),
                            const SizedBox(width: 6),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Positioned(top: -7, left: _stubWidth - 7, child: _Notch()),
          const Positioned(bottom: -7, left: _stubWidth - 7, child: _Notch()),
        ],
      ),
    );
  }
}

/// Punched edge of a paper ticket.
class _Notch extends StatelessWidget {
  const _Notch();

  @override
  Widget build(BuildContext context) => Container(
        width: 14,
        height: 14,
        decoration: BoxDecoration(
          color: AppColors.canvas,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.borderSubtle),
        ),
      );
}
