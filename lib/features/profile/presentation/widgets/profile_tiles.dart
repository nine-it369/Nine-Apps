part of '../screens/profile_screen.dart';

/// Carbon header with the logout button.
class _AccountHeader extends StatelessWidget {
  final bool isVerified;
  final VoidCallback? onLogout;

  const _AccountHeader({required this.isVerified, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    return LightStatusBar(
      child: NinePatternHeader(
        title: 'Akun',
        subtitle: 'Gaspol terus!',
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        actions: [
          if (isVerified)
            const Tooltip(
              message: 'Akun Terverifikasi',
              child: Icon(TablerIcons.circle_check_filled, size: 18, color: AppColors.primary),
            ),
          if (onLogout != null) ...[
            const SizedBox(width: 12),
            HeaderIconButton(
              icon: TablerIcons.logout,
              tooltip: 'Keluar dari Akun',
              onTap: onLogout!,
            ),
          ],
        ],
      ),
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
          SectionTitle(title),
          BentoCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (index, tile) in tiles.indexed) ...[
                  if (index > 0) const Divider(height: 1, indent: 72, color: AppColors.border),
                  tile,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TileAction {
  final String label;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;

  const _TileAction({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isPrimary = false,
  });
}

class _Tile extends StatelessWidget {
  final NineArt art;
  final String title;
  final String subtitle;

  final VoidCallback? onTap;

  /// Whether the dropdown under the tile is open; null for a tile that opens a page.
  final bool? isOpen;

  /// Replaces the chevron with a small button.
  final _TileAction? action;

  const _Tile({
    required this.art,
    required this.title,
    required this.subtitle,
    this.onTap,
    this.isOpen,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final button = action;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            NineArtTile(art),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.labelLarge,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodyCompact,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (button == null)
              AnimatedRotation(
                turns: isOpen ?? false ? 0.5 : 0,
                duration: const Duration(milliseconds: 180),
                child: Icon(
                  isOpen == null ? TablerIcons.chevron_right : TablerIcons.chevron_down,
                  size: 16,
                  color: AppColors.textMuted,
                ),
              )
            else
              NinePillButton(
                compact: true,
                label: button.label,
                leading: button.icon,
                secondary: !button.isPrimary,
                height: 36,
                onPressed: button.onTap,
              ),
          ],
        ),
      ),
    );
  }
}
