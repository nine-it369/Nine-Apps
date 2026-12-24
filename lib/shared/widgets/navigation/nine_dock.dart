import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_shadows.dart';
import '../../../core/theme/app_text_styles.dart';

class NineDockTab {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final int badgeCount;

  const NineDockTab({
    required this.label,
    required this.icon,
    required this.activeIcon,
    this.badgeCount = 0,
  });
}

/// Floating Apple HIG tab bar with an Obsidian Black pill sliding to the active tab.
class NineDock extends StatelessWidget {
  static const double _height = 64;

  final List<NineDockTab> tabs;
  final int currentIndex;
  final ValueChanged<int> onSelect;

  const NineDock({
    super.key,
    required this.tabs,
    required this.currentIndex,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Container(
      constraints: const BoxConstraints(maxWidth: 420),
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppShadows.floatingDock,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: SizedBox(
          height: _height,
          child: Stack(
            children: [
              AnimatedAlign(
                alignment: Alignment(-1 + 2 * currentIndex / (tabs.length - 1), 0),
                duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
                child: FractionallySizedBox(
                  widthFactor: 1 / tabs.length,
                  heightFactor: 1,
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: AppColors.obsidian,
                        borderRadius: AppRadius.pillRadius,
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (index, tab) in tabs.indexed)
                    Expanded(
                      child: _DockButton(
                        tab: tab,
                        selected: index == currentIndex,
                        onTap: () => onSelect(index),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockButton extends StatelessWidget {
  final NineDockTab tab;
  final bool selected;
  final VoidCallback onTap;

  const _DockButton({required this.tab, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.textInverse : AppColors.dockInactiveGrey;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.pillRadius,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Badge.count(
              count: tab.badgeCount,
              isLabelVisible: tab.badgeCount > 0,
              backgroundColor: AppColors.danger,
              child: Icon(selected ? tab.activeIcon : tab.icon, size: 22, color: color),
            ),
            const SizedBox(height: 2),
            Text(
              tab.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
              style: AppTextStyles.labelSmall.copyWith(
                color: color,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
