part of '../screens/profile_screen.dart';

/// Carbon header with the logout button.
class _AccountHeader extends StatelessWidget {
  final bool isVerified;
  final VoidCallback? onLogout;

  const _AccountHeader({required this.isVerified, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return NinePatternHeader(
      title: 'Akun',
      subtitle: 'Gaspol terus!',
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      actions: [
        if (isVerified)
          const Tooltip(
            message: 'Akun Terverifikasi',
            child: Icon(TablerIcons.circle_check_filled, size: 18, color: AppColors.primary),
          ),
        if (onLogout != null) ...[
          const SizedBox(width: 12),
          Tooltip(
            message: 'Keluar dari Akun',
            child: Material(
              color: AppColors.textInverse.withValues(alpha: 0.1),
              shape: RoundedRectangleBorder(
                borderRadius: AppRadius.squircleRadius,
                side: BorderSide(color: AppColors.textInverse.withValues(alpha: 0.15)),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onLogout,
                child: const SizedBox.square(
                  dimension: 44,
                  child: Icon(TablerIcons.logout, size: 18, color: AppColors.textInverse),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Section heading with its tiles in one white card.
class _Group extends StatelessWidget {
  final String title;
  final List<Widget> tiles;

  const _Group(this.title, this.tiles);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        children: [
          AccountSectionTitle(title),
          BentoCard(
            padding: EdgeInsets.zero,
            child: Column(children: tiles),
          ),
        ],
      ),
    );
  }
}

class _TileAction {
  final String label;
  final IconData icon;
  final bool isDark;
  final VoidCallback onTap;

  const _TileAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isDark = false,
  });
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  /// Status dot on the icon.
  final Color? dot;
  final VoidCallback? onTap;

  /// Replaces the chevron with a small button.
  final _TileAction? action;

  const _Tile({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.dot,
    this.onTap,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final dotColor = dot;
    final button = action;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Stack(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: AppRadius.mdRadius,
                  ),
                  child: Icon(icon, size: 18, color: AppColors.ink),
                ),
                if (dotColor != null)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      width: 11,
                      height: 11,
                      decoration: BoxDecoration(
                        color: dotColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.surface, width: 2),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelLarge.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (button == null)
              const Icon(TablerIcons.chevron_right, size: 13, color: AppColors.textSecondary)
            else
              SizedBox(
                width: 112,
                child: NinePillButton(
                  label: button.label,
                  leading: button.icon,
                  secondary: !button.isDark,
                  height: 36,
                  onPressed: button.onTap,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
