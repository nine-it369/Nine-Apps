part of '../screens/profile_screen.dart';

BoxDecoration get _memberCardDecoration => BoxDecoration(
      color: AppColors.obsidian,
      borderRadius: AppRadius.dialogRadius,
      border: Border.all(color: AppColors.textInverse.withValues(alpha: 0.12)),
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
                  color: AppColors.surface,
                  borderRadius: AppRadius.squircleRadius,
                ),
                child: Text(
                  initials,
                  style: AppTextStyles.tabularLarge.copyWith(color: AppColors.ink),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user.name,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textInverse,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      email.isEmpty ? user.phone : '${user.phone} • $email',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyCompact.copyWith(
                        color: AppColors.textInverse.withValues(alpha: 0.72),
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
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(color: AppColors.textInverse.withValues(alpha: 0.12)),
              ),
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
                  VerticalDivider(
                    width: 25,
                    color: AppColors.textInverse.withValues(alpha: 0.12),
                  ),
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
            NineArtTile.dark(art, size: 38),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTextStyles.microHeader.copyWith(
                      color: AppColors.textInverse.withValues(alpha: 0.65),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        text: value,
                        style: AppTextStyles.tabularLarge.copyWith(
                          color: AppColors.textInverse,
                        ),
                        children: [
                          TextSpan(
                            text: ' $unit',
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              TablerIcons.chevron_right,
              size: 16,
              color: AppColors.textInverse.withValues(alpha: 0.54),
            ),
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
            style: AppTextStyles.titleMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textInverse,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Satu akun untuk servis bengkel, Nine Mall, dan N-Coins.',
            style: AppTextStyles.bodyCompact.copyWith(
              color: AppColors.textInverse.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 16),
          NinePillButton(
            label: 'Masuk',
            onDark: true,
            isLoading: isLoading,
            onPressed: () => openAuthScreen(context, channel: AuthChannel.garage),
          ),
          const SizedBox(height: 8),
          NinePillButton(
            label: 'Daftar Akun Baru',
            secondary: true,
            onDark: true,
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
