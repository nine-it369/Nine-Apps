part of '../screens/profile_screen.dart';

BoxDecoration get _memberCardDecoration => BoxDecoration(
      color: AppColors.surface,
      borderRadius: AppRadius.dialogRadius,
      border: Border.all(color: AppColors.borderSubtle),
      boxShadow: AppShadows.bentoCard,
    );

/// Name, contact and the dark wallet bar.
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
                  color: AppColors.ink,
                  borderRadius: AppRadius.squircleRadius,
                ),
                child: Text(
                  initials,
                  style: AppTextStyles.tabularLarge.copyWith(color: AppColors.primary),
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF141716), Color(0xFF1E2328), Color(0xFF141716)],
              ),
              borderRadius: AppRadius.cardRadius,
              border: Border.all(color: AppColors.textInverse.withValues(alpha: 0.1)),
            ),
            child: IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: _WalletItem(
                      icon: TablerIcons.coin,
                      iconBackground: AppColors.warning,
                      iconColor: AppColors.textInverse,
                      label: 'N-COINS',
                      labelColor: const Color(0xFFFBBF24),
                      value: coins,
                      unit: 'Poin',
                      onTap: () => unawaited(context.push(RouteNames.loyalty)),
                    ),
                  ),
                  VerticalDivider(
                    width: 25,
                    color: AppColors.textInverse.withValues(alpha: 0.1),
                  ),
                  Expanded(
                    child: _WalletItem(
                      icon: TablerIcons.ticket,
                      iconBackground: AppColors.primary,
                      iconColor: AppColors.ink,
                      label: 'VOUCHER',
                      labelColor: AppColors.primary,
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
  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String label;
  final Color labelColor;
  final String value;
  final String unit;
  final VoidCallback onTap;

  const _WalletItem({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.label,
    required this.labelColor,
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
            const SizedBox(height: 52),
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: AppRadius.mdRadius,
              ),
              child: Icon(icon, size: 18, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: AppTextStyles.microHeader.copyWith(color: labelColor)),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        text: value,
                        style: AppTextStyles.tabularMedium
                            .copyWith(color: AppColors.textInverse),
                        children: [
                          TextSpan(
                            text: ' $unit',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textInverse.withValues(alpha: 0.7),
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
              size: 12,
              color: AppColors.textInverse.withValues(alpha: 0.4),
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
            onPressed: () => unawaited(context.push(RouteNames.login)),
          ),
          const SizedBox(height: 8),
          NinePillButton(
            label: 'Daftar Akun Baru',
            secondary: true,
            height: 44,
            onPressed: () => unawaited(context.push(RouteNames.register)),
          ),
        ],
      ),
    );
  }
}
