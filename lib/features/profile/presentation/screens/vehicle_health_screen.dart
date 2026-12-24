import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../accessories/presentation/utils/accessory_formatters.dart';
import '../../../home/presentation/blocs/home_bloc.dart';
import '../../domain/entities/account_extras_entity.dart';
import '../widgets/account_sub_screen.dart';

/// SCR-25: Kesehatan & Odometer.
class VehicleHealthScreen extends StatelessWidget {
  final VehicleHealthEntity? health;

  const VehicleHealthScreen({super.key, required this.health});

  @override
  Widget build(BuildContext context) {
    const title = 'Kesehatan & Odometer';
    const subtitle = 'Diagnostik kelistrikan & sistem lampu';
    final report = health;
    if (report == null) {
      return const AccountSubScreen(
        title: title,
        subtitle: subtitle,
        comingSoon: 'Diagnostik kendaraan sedang disiapkan.',
      );
    }
    final vehicle = context.watch<HomeBloc>().state.activeVehicle;
    return AccountSubScreen(
      title: title,
      subtitle: subtitle,
      children: [
        BentoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Kondisi Sistem Kendaraan',
                          style: AppTextStyles.labelMedium
                              .copyWith(fontWeight: FontWeight.w700),
                        ),
                        if (vehicle != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            '${vehicle.name} • Odometer '
                            '${AccessoryFormatters.kilometers(vehicle.odometerKm)}',
                            style: AppTextStyles.bodySmall
                                .copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  NineTinyPill.green('${report.score}% Prima'),
                ],
              ),
              const Divider(height: 25, color: AppColors.borderSubtle),
              for (final (index, metric) in report.metrics.indexed) ...[
                if (index > 0) const SizedBox(height: 16),
                _MetricBar(metric),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        NinePillButton(
          label: 'Jadwalkan Safety Check Gratis',
          leading: TablerIcons.calendar_plus,
          onPressed: () => unawaited(context.push(RouteNames.booking)),
        ),
      ],
    );
  }
}

class _MetricBar extends StatelessWidget {
  final HealthMetricEntity metric;

  const _MetricBar(this.metric);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                metric.label,
                style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              metric.value,
              style: AppTextStyles.mono.copyWith(
                color: metric.isHighlighted ? AppColors.successText : AppColors.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: metric.ratio,
            minHeight: 8,
            backgroundColor: AppColors.surfaceSubtle,
            valueColor: const AlwaysStoppedAnimation(AppColors.ink),
          ),
        ),
      ],
    );
  }
}
