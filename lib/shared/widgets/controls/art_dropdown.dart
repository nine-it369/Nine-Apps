import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';
import '../media/nine_art.dart';

class ArtDropdownItem {
  final NineArt art;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const ArtDropdownItem({
    required this.art,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.selected = false,
  });
}

/// Menu that unfolds right under the control made by [builder].
class ArtDropdown extends StatelessWidget {
  /// Menu width; it shrinks on narrow screens.
  static const double _maxWidth = 296;
  static const double _shadowRoom = 16;

  final List<ArtDropdownItem> items;

  /// Lines the menu up with the right edge of the control.
  final bool alignEnd;
  final Widget Function(BuildContext context, bool isOpen, VoidCallback toggle) builder;

  const ArtDropdown({
    super.key,
    required this.items,
    required this.builder,
    this.alignEnd = false,
  });

  @override
  Widget build(BuildContext context) {
    final width = (MediaQuery.sizeOf(context).width - 32).clamp(0.0, _maxWidth);
    return MenuAnchor(
        // The panel brings its own margin, which leaves room for its shadow.
        alignmentOffset: Offset(alignEnd ? -(width + _shadowRoom) : -_shadowRoom, 8 - _shadowRoom),
        clipBehavior: Clip.none,
        style: MenuStyle(
          alignment: alignEnd ? AlignmentDirectional.bottomEnd : AlignmentDirectional.bottomStart,
          backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
          shadowColor: const WidgetStatePropertyAll(Colors.transparent),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(0),
          padding: const WidgetStatePropertyAll(EdgeInsets.zero),
        ),
        menuChildren: [
          _Panel(items: items, width: width, alignEnd: alignEnd),
        ],
        builder: (context, controller, _) => builder(context, controller.isOpen, () {
          unawaited(HapticFeedback.lightImpact());
          controller.isOpen ? controller.close() : controller.open();
        }),
    );
  }
}

class _Panel extends StatelessWidget {
  final List<ArtDropdownItem> items;
  final double width;
  final bool alignEnd;

  const _Panel({required this.items, required this.width, required this.alignEnd});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Opacity(
        opacity: t,
        child: Transform.scale(
          scale: 0.94 + 0.06 * t,
          alignment: alignEnd ? Alignment.topRight : Alignment.topLeft,
          child: child,
        ),
      ),
      child: Container(
        width: width,
        margin: const EdgeInsets.all(ArtDropdown._shadowRoom),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.dialogRadius,
          border: Border.all(color: AppColors.borderSubtle),
          boxShadow: const [
            BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [for (final item in items) _Row(item)],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final ArtDropdownItem item;

  const _Row(this.item);

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: item.selected,
      child: MenuItemButton(
        onPressed: () {
          unawaited(HapticFeedback.selectionClick());
          item.onTap();
        },
        style: MenuItemButton.styleFrom(
          backgroundColor: item.selected ? AppColors.limeWash : AppColors.surface,
          foregroundColor: AppColors.ink,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          minimumSize: const Size(0, 60),
          shape: RoundedRectangleBorder(borderRadius: AppRadius.cardRadius),
        ),
        leadingIcon: NineArtTile(item.art, size: 40),
        trailingIcon: item.selected
            ? const Icon(TablerIcons.circle_check_filled, size: 20, color: AppColors.primaryDark)
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.labelLarge,
            ),
            const SizedBox(height: 2),
            Text(
              item.subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
