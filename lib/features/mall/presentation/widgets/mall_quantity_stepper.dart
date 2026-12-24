import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Compact slate "- 1 +" control of the prototype.
class MallQuantityStepper extends StatelessWidget {
  final int value;
  final int max;
  final ValueChanged<int> onChanged;

  const MallQuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.max = 99,
  });

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _button(TablerIcons.minus, 'Kurangi jumlah', value > 1 ? value - 1 : null),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 20),
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          _button(TablerIcons.plus, 'Tambah jumlah', value < max ? value + 1 : null),
        ],
      ),
    );
  }

  Widget _button(IconData icon, String tooltip, int? next) => IconButton(
        tooltip: tooltip,
        constraints: const BoxConstraints.tightFor(width: 36, height: 42),
        padding: EdgeInsets.zero,
        icon: Icon(icon, size: 13, color: next == null ? AppColors.brandLightGrey : AppColors.ink),
        onPressed: next == null ? null : () => onChanged(next),
      );
}
