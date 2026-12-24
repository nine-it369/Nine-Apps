part of '../screens/profile_screen.dart';

BoxDecoration get _memberCardDecoration => BoxDecoration(
      color: AppColors.surface,
      borderRadius: AppRadius.dialogRadius,
      border: Border.all(color: AppColors.borderSubtle),
      boxShadow: AppShadows.bentoCard,
    );

/// Name, contact, N-Coins and vouchers.
class _MemberCard extends StatelessWidget {
  final ProfileState state;

  const _MemberCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final user = state.user;
    final initials = user.name
        .split(' ')
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word[0].toUpperCase())
        .join();
    final email = user.email ?? '';
    final coins = NumberFormat.decimalPattern('id_ID').format(user.nineKoinBalance);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _memberCardDecoration,
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: AppRadius.squircleRadius,
                ),
                child: Text(
                  initials,
                  style: AppTextStyles.tabularLarge,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style:
                          AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      email.isEmpty ? user.phone : '${user.phone} • $email',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyCompact.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          DecoratedBox(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _WalletItem(
                      art: NineArt.coin,
                      label: 'N-Coins',
                      value: coins,
                      unit: 'Poin',
                      onTap: () => unawaited(context.push(RouteNames.loyalty)),
                    ),
                  ),
                  const VerticalDivider(width: 25, color: AppColors.border),
                  Expanded(
                    child: _WalletItem(
                      art: NineArt.voucher,
                      label: 'Voucher',
                      value: '${state.vouchers.where((v) => v.isActive).length}',
                      unit: 'Kupon',
                      onTap: () => unawaited(context.push(RouteNames.vouchers)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WalletItem extends StatelessWidget {
  final NineArt art;
  final String label;
  final String value;
  final String unit;
  final VoidCallback onTap;

  const _WalletItem({
    required this.art,
    required this.label,
    required this.value,
    required this.unit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          unawaited(HapticFeedback.lightImpact());
          onTap();
        },
        child: Row(
          children: [
            // Touch height of the item.
            const SizedBox(height: 60),
            NineArtTile(art, size: 38),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTextStyles.microHeader),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        text: value,
                        style: AppTextStyles.tabularLarge,
                        children: [
                          TextSpan(
                            text: ' $unit',
                            style: AppTextStyles.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(TablerIcons.chevron_right, size: 16, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

/// Takes the place of the member card while nobody is signed in.
class _SignInCard extends StatelessWidget {
  final bool isLoading;

  const _SignInCard({required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _memberCardDecoration,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Masuk ke Akun Nine',
            style: AppTextStyles.titleMedium.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Belanja, booking servis, dan kumpulkan N-Coins dengan satu akun.',
            style: AppTextStyles.bodyCompact.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 16),
          NinePillButton(
            label: 'Masuk',
            isLoading: isLoading,
            onPressed: () => openAuthScreen(context, channel: AuthChannel.garage),
          ),
          const SizedBox(height: 8),
          NinePillButton(
            label: 'Daftar Akun Baru',
            secondary: true,
            height: 44,
            onPressed: () => openAuthScreen(
              context,
              channel: AuthChannel.garage,
              route: RouteNames.register,
            ),
          ),
        ],
      ),
    );
  }
}
