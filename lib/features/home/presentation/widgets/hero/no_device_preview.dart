import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../../core/router/route_names.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/theme/app_spacing.dart';
import '../../../../../core/theme/app_text_styles.dart';
import '../../../../../shared/widgets/hero/hero_hud.dart';

/// Invites the customer to link a first device.
class NoDevicePreview extends StatelessWidget {
  const NoDevicePreview({super.key});

  @override
  Widget build(BuildContext context) {
    void go(String route) {
      unawaited(HapticFeedback.lightImpact());
      GoRouter.maybeOf(context)?.go(route);
    }

    return ColoredBox(
      color: AppColors.obsidian,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.space6,
            64,
            AppSpacing.space6,
            HeroStage.sheetOverlap + AppSpacing.space3,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(TablerIcons.device_mobile_plus, size: 36, color: AppColors.primary),
              const SizedBox(height: AppSpacing.space3),
              Text(
                'Belum Ada Aksesoris Tertaut',
                textAlign: TextAlign.center,
                style: AppTextStyles.titleMedium.copyWith(color: AppColors.textInverse),
              ),
              const SizedBox(height: AppSpacing.space1),
              Text(
                'Tautkan GPS, dashcam, atau Smart Lamp untuk memantau kendaraan dari sini.',
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyCompact.copyWith(
                  color: AppColors.textInverse.withValues(alpha: 0.72),
                ),
              ),
              const SizedBox(height: AppSpacing.space4),
              Row(
                children: [
                  Expanded(
                    child: NineButton(
                      text: 'Tautkan Perangkat',
                      size: NineSize.sm,
                      onPressed: () => go(RouteNames.accessories),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space2),
                  Expanded(
                    child: NineButton.smokedGlass(
                      text: 'Belanja Mall',
                      size: NineSize.sm,
                      onPressed: () => go(RouteNames.mall),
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
