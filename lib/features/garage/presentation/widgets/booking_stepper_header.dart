import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Five-step circular icon stepper matching `D:\Garage Website\Frontend\app\components\booking\BookingStepper.vue`.
///
/// - Completed (`step < currentStep`): Solid Obsidian Black (`#231F20`) with crisp white icon.
/// - Active (`step == currentStep`): Pure white with 2px Nine Lime (`#8DC63F`) ring & black icon.
/// - Upcoming (`step > currentStep`): Subtle neutral surface with hairline border & muted icon.
class BookingStepperHeader extends StatelessWidget {
  static const labels = ['Kontak', 'Kendaraan', 'Layanan', 'Jadwal', 'Review'];

  static const _icons = [
    TablerIcons.user,
    TablerIcons.car,
    TablerIcons.shopping_bag,
    TablerIcons.calendar,
    TablerIcons.circle_check,
  ];

  final int currentStep;
  final ValueChanged<int> onStepTapped;

  const BookingStepperHeader({
    super.key,
    required this.currentStep,
    required this.onStepTapped,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: _StepNode(
                index: i,
                label: labels[i],
                icon: _icons[i],
                isCompleted: i + 1 < currentStep,
                isActive: i + 1 == currentStep,
                showLeftLine: i > 0,
                showRightLine: i < labels.length - 1,
                leftLineActive: i < currentStep,
                rightLineActive: i + 1 < currentStep,
                onTap: () => onStepTapped(i + 1),
              ),
            ),
        ],
      ),
    );
  }
}

class _StepNode extends StatelessWidget {
  final int index;
  final String label;
  final IconData icon;
  final bool isCompleted;
  final bool isActive;
  final bool showLeftLine;
  final bool showRightLine;
  final bool leftLineActive;
  final bool rightLineActive;
  final VoidCallback onTap;

  const _StepNode({
    required this.index,
    required this.label,
    required this.icon,
    required this.isCompleted,
    required this.isActive,
    required this.showLeftLine,
    required this.showRightLine,
    required this.leftLineActive,
    required this.rightLineActive,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bgColor = isCompleted
        ? AppColors.ink
        : isActive
            ? AppColors.surface
            : AppColors.surfaceSubtle;
    final borderColor = isActive
        ? AppColors.primary
        : isCompleted
            ? AppColors.ink
            : AppColors.border;
    final iconColor = isCompleted
        ? AppColors.textInverse
        : isActive
            ? AppColors.ink
            : AppColors.textMuted;
    final labelColor = isActive || isCompleted ? AppColors.ink : AppColors.textMuted;

    return Semantics(
      button: true,
      selected: isActive,
      label: 'Langkah ${index + 1}: $label',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: 36,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: showLeftLine
                            ? Container(
                                height: 1.5,
                                color: leftLineActive ? AppColors.ink : AppColors.border,
                              )
                            : const SizedBox.shrink(),
                      ),
                      Expanded(
                        child: showRightLine
                            ? Container(
                                height: 1.5,
                                color: rightLineActive ? AppColors.ink : AppColors.border,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: bgColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: borderColor,
                        width: isActive ? 2 : 1,
                      ),
                    ),
                    child: Icon(
                      isCompleted ? TablerIcons.check : icon,
                      size: 16,
                      color: iconColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                maxLines: 1,
                style: AppTextStyles.caption.copyWith(
                  color: labelColor,
                  fontWeight: isActive
                      ? FontWeight.w700
                      : isCompleted
                          ? FontWeight.w600
                          : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
