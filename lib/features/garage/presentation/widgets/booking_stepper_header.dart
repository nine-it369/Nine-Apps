import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Five progress segments with tappable step labels.
class BookingStepperHeader extends StatelessWidget {
  static const labels = ['Kontak', 'Kendaraan', 'Layanan', 'Jadwal', 'E-SPK'];

  final int currentStep;
  final ValueChanged<int> onStepTapped;

  const BookingStepperHeader({
    super.key,
    required this.currentStep,
    required this.onStepTapped,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                button: true,
                selected: i + 1 == currentStep,
                label: 'Langkah ${i + 1}: ${labels[i]}',
                excludeSemantics: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onStepTapped(i + 1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Column(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          height: 6,
                          decoration: BoxDecoration(
                            color: i < currentStep ? AppColors.primary : AppColors.border,
                            borderRadius: AppRadius.pillRadius,
                          ),
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            '${i + 1}. ${labels[i]}',
                            style: AppTextStyles.caption.copyWith(
                              color: i < currentStep ? AppColors.ink : AppColors.textSecondary,
                              fontWeight: i + 1 == currentStep ? FontWeight.w700 : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
