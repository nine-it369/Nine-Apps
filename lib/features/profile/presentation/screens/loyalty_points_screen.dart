import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../mall/presentation/widgets/mall_shared_widgets.dart';
import '../../domain/entities/customer_account_entities.dart';
import '../blocs/koin_history_cubit.dart';
import '../blocs/profile_bloc.dart';
import '../widgets/account_sub_screen.dart';

final _points = NumberFormat.decimalPattern('id_ID');

/// SCR-26: Nine VIP Pass & N-Coins.
class LoyaltyPointsScreen extends StatelessWidget {
  const LoyaltyPointsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final balance = context.select((ProfileBloc bloc) => bloc.state.user.nineKoinBalance);
    return AccountSubScreen(
      title: 'Nine VIP Pass & N-Coins',
      subtitle: 'Saldo poin loyalitas & riwayat penukaran',
      children: [
        _PassCard(balance: balance),
        const SizedBox(height: 14),
        BlocBuilder<KoinHistoryCubit, KoinHistoryState>(
          builder: (context, state) => _HistoryCard(state: state),
        ),
      ],
    );
  }
}

class _PassCard extends StatelessWidget {
  final int balance;

  const _PassCard({required this.balance});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.ink, borderRadius: AppRadius.cardRadius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              NineTinyPill(
                'VIP GOLD PASS',
                background: AppColors.primary.withValues(alpha: 0.2),
                foreground: AppColors.primary,
              ),
              const Spacer(),
              const Icon(TablerIcons.crown, size: 20, color: AppColors.gold),
            ],
          ),
          const SizedBox(height: 12),
          Text.rich(
            TextSpan(
              text: _points.format(balance),
              style: AppTextStyles.monoLarge.copyWith(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textInverse,
              ),
              children: [
                TextSpan(
                  text: ' N-Coins',
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.textInverse.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            // The backend values one coin at one rupiah.
            'Setara dengan potongan tunai ${formatMallRupiah(balance)} saat checkout',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textInverse.withValues(alpha: 0.75),
            ),
          ),
          const SizedBox(height: 14),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.ink,
              minimumSize: const Size.fromHeight(44),
              shape: const StadiumBorder(),
            ),
            onPressed: () => context.push(RouteNames.mallCart),
            child: Text(
              'Gunakan Poin di Keranjang',
              style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryCard extends StatelessWidget {
  final KoinHistoryState state;

  const _HistoryCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final rows = state.transactions;
    final error = state.errorMessage;
    return BentoCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            color: AppColors.surfaceMuted,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text(
              'RIWAYAT POIN TERBARU',
              style: AppTextStyles.tabularSmall.copyWith(letterSpacing: 0.6),
            ),
          ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Text(
                    error,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 10),
                  NinePillButton(
                    label: 'Coba Lagi',
                    secondary: true,
                    height: 44,
                    onPressed: () => context.read<KoinHistoryCubit>().load(),
                  ),
                ],
              ),
            )
          else if (rows == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
            )
          else if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Belum ada transaksi N-Coins. Poin didapat dari belanja di Nine Mall.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
              ),
            )
          else
            for (final (index, row) in rows.indexed) ...[
              if (index > 0) const Divider(height: 1, color: AppColors.borderSubtle),
              _HistoryRow(row),
            ],
        ],
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  final KoinTransactionEntity row;

  const _HistoryRow(this.row);

  @override
  Widget build(BuildContext context) {
    final date = row.createdAt;
    final earned = row.amount > 0;
    return Padding(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.description,
                  style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                ),
                if (date != null)
                  Text(
                    formatAccountDate(date),
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${earned ? '+' : ''}${_points.format(row.amount)}',
            style: AppTextStyles.mono.copyWith(
              fontWeight: FontWeight.w800,
              color: earned ? AppColors.successText : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
