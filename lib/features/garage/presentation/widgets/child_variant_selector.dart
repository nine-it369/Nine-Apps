import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/variant_entity.dart';

/// Inline sub-variant picker: colour dots when every option is a colour, pills
/// otherwise.
class ChildVariantSelector extends StatelessWidget {
  final String title;
  final List<VariantEntity> children;
  final int? selectedId;
  final ValueChanged<VariantEntity> onSelected;

  const ChildVariantSelector({
    super.key,
    required this.title,
    required this.children,
    required this.selectedId,
    required this.onSelected,
  });

  // Longer names first: "Ice Blue" must not match plain "blue".
  static const _swatches = {
    'ice blue': Color(0xFF00D2FF),
    'blue': Color(0xFF2563EB),
    'red': Color(0xFFED1C24),
    'green': Color(0xFF8DC63F),
    'amber': Color(0xFFBA983D),
    'yellow': Color(0xFFFACC15),
    'purple': Color(0xFF9333EA),
    'pink': Color(0xFFEC4899),
    'orange': Color(0xFFF97316),
  };

  static Color? swatchFor(String name) {
    final lower = name.toLowerCase();
    for (final entry in _swatches.entries) {
      if (RegExp('\\b${entry.key}\$').hasMatch(lower)) return entry.value;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final selected = children.where((c) => c.id == selectedId).firstOrNull;
    final colors = [for (final c in children) swatchFor(c.name)];
    final asDots =
        children.length > 1 && !colors.contains(null) && colors.toSet().length == colors.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                title.toUpperCase(),
                style: AppTextStyles.tabularXs.copyWith(letterSpacing: 0.5),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                selected?.displayName ?? 'Wajib dipilih',
                textAlign: TextAlign.right,
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w700,
                  color: selected == null ? AppColors.dangerText : AppColors.limeText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: asDots ? 0 : 6,
          runSpacing: asDots ? 0 : 6,
          children: [
            for (var i = 0; i < children.length; i++)
              if (asDots)
                _Dot(
                  color: colors[i]!,
                  label: children[i].displayName,
                  selected: children[i].id == selectedId,
                  onTap: children[i].isInStock ? () => onSelected(children[i]) : null,
                )
              else
                _Pill(
                  label: children[i].displayName,
                  selected: children[i].id == selectedId,
                  onTap: children[i].isInStock ? () => onSelected(children[i]) : null,
                ),
          ],
        ),
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  final Color color;
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _Dot({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: onTap == null ? '$label (Habis)' : label,
      child: Semantics(
        button: true,
        selected: selected,
        enabled: onTap != null,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: SizedBox.square(
            dimension: 44,
            child: Center(
              child: Container(
                width: 34,
                height: 34,
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? color : Colors.transparent,
                    width: 2,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: onTap == null ? color.withValues(alpha: 0.25) : color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  const _Pill({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final soldOut = onTap == null;
    return Semantics(
      button: true,
      selected: selected,
      enabled: !soldOut,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.mdRadius,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : AppColors.surfaceMuted,
            borderRadius: AppRadius.mdRadius,
            border: Border.all(
              color: selected ? AppColors.primary : AppColors.borderSubtle,
              width: selected ? 2 : 1,
            ),
          ),
          child: Text(
            soldOut ? '$label (Habis)' : label,
            style: AppTextStyles.caption.copyWith(
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              color: soldOut
                  ? AppColors.textMuted
                  : selected
                      ? AppColors.ink
                      : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
