import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/layout/light_status_bar.dart';
import '../../../accessories/presentation/widgets/iot_modals.dart';
import '../../domain/entities/gps_entities.dart';
import '../blocs/gps_bloc.dart';

/// SCR-16: GPS Telemetry Detail Cockpit (`/iot/gps`).
class GpsDetailScreen extends StatelessWidget {
  const GpsDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GpsBloc, GpsState>(
      listenWhen: (prev, curr) =>
          prev.feedbackMessage != curr.feedbackMessage ||
          prev.errorMessage != curr.errorMessage,
      listener: (context, state) {
        final msg = state.feedbackMessage ?? state.errorMessage;
        if (msg != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(msg)),
          );
        }
      },
      builder: (context, state) {
        if (state.status == GpsLoadStatus.loading && state.telemetry == null) {
          return const Scaffold(
            backgroundColor: AppColors.canvas,
            body: NineScreenLoading(message: 'Menghubungkan ke Nine GPS 4G...'),
          );
        }

        if (state.status == GpsLoadStatus.error && state.telemetry == null) {
          return Scaffold(
            backgroundColor: AppColors.canvas,
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.screenGutter),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerLeft,
                      child: NineBackButton(
                        onPressed: () =>
                            unawaited(Navigator.of(context).maybePop()),
                      ),
                    ),
                    const Spacer(),
                    NineErrorState(
                      title: 'GPS Belum Tersedia',
                      message: state.errorMessage ??
                          'Layanan GPS IoT belum terhubung.',
                      onRetry: () => context
                          .read<GpsBloc>()
                          .add(const LoadGpsOverviewEvent()),
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          );
        }

        final telemetry = state.telemetry;
        if (telemetry == null) return const SizedBox.shrink();

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SingleChildScrollView(
            child: Column(
              children: [
                _buildMapStage(context, state, telemetry),
                NineCurvedSheetContainer(
                  child: _buildTelemetrySheet(context, state, telemetry),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMapStage(
    BuildContext context,
    GpsState state,
    GpsTelemetryEntity telemetry,
  ) {
    return LightStatusBar(
      child: SizedBox(
        height: 360,
        width: double.infinity,
        child: ColoredBox(
        color: NineColors.stageDark,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: state.isSatelliteLayer ? 0.72 : 0.92,
              child: Image.asset(
                'assets/images/gps_map_view.jpg',
                fit: BoxFit.cover,
              ),
            ),
            if (state.zones.isNotEmpty)
              CustomPaint(
                painter: _GpsZoneOverlayPainter(points: state.zones.first.points),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.obsidian.withValues(alpha: 0.72),
                    AppColors.obsidian.withValues(alpha: 0.12),
                    AppColors.obsidian.withValues(alpha: 0.65),
                  ],
                ),
              ),
            ),
            SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenGutter,
                  AppSpacing.space2,
                  AppSpacing.screenGutter,
                  AppSpacing.space8,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildTopHudBar(context, telemetry),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const NineRadarPulsePin(
                          size: 56,
                          icon: Icon(
                            TablerIcons.car,
                            size: 16,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.space2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.space3,
                            vertical: AppSpacing.space1,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.obsidian.withValues(alpha: 0.9),
                            borderRadius: AppRadius.pillRadius,
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Text(
                            '${telemetry.vehicleName} • ${telemetry.speedKmh} km/jam',
                            style: AppTextStyles.mono.copyWith(
                              color: AppColors.textInverse,
                            ),
                          ),
                        ),
                      ],
                    ),
                    _buildBottomHudBar(context, state, telemetry),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildTopHudBar(BuildContext context, GpsTelemetryEntity telemetry) {
    return Row(
      children: [
        NineBackButton.glass(
          onPressed: () => unawaited(Navigator.of(context).maybePop()),
        ),
        const SizedBox(width: AppSpacing.space2),
        Expanded(
          child: NineSpringTap(
            onTap: () => unawaited(
              showIotBatteryModal(
                context: context,
                deviceName: telemetry.deviceName,
                batteryPercent: telemetry.batteryPercent,
                activeMode: telemetry.batteryMode,
                onSelectMode: (mode) => context
                    .read<GpsBloc>()
                    .add(ChangeGpsBatteryModeEvent(mode)),
              ),
            ),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
              decoration: BoxDecoration(
                color: AppColors.obsidian.withValues(alpha: 0.88),
                borderRadius: AppRadius.squircleRadius,
                border: Border.all(
                  color: AppColors.textInverse.withValues(alpha: 0.18),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    TablerIcons.map_pin,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: AppSpacing.space2),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          telemetry.deviceName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.labelMedium.copyWith(
                            color: AppColors.textInverse,
                          ),
                        ),
                        Text(
                          '${telemetry.isOnline ? 'Online' : 'Offline'} • Baterai ${telemetry.batteryPercent}%',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomHudBar(
    BuildContext context,
    GpsState state,
    GpsTelemetryEntity telemetry,
  ) {
    return Row(
      children: [
        NineButton.smokedGlass(
          iconOnly: true,
          size: NineSize.sm,
          icon: const Icon(TablerIcons.refresh, size: 18),
          onPressed: () =>
              context.read<GpsBloc>().add(const RefreshGpsLocationEvent()),
        ),
        const SizedBox(width: AppSpacing.space2),
        Expanded(
          child: NineSpringTap(
            onTap: () => unawaited(context.push(RouteNames.iotGeofence)),
            child: Container(
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
              decoration: BoxDecoration(
                color: AppColors.obsidian.withValues(alpha: 0.88),
                borderRadius: AppRadius.pillRadius,
                border: Border.all(
                  color: AppColors.textInverse.withValues(alpha: 0.18),
                ),
              ),
              alignment: Alignment.centerLeft,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Text(
                  '${telemetry.activeZoneName} • ${telemetry.isInsideZone ? 'Di Dalam Area' : 'Di Luar Area'}',
                  maxLines: 1,
                  style: AppTextStyles.labelSmall.copyWith(
                    color: AppColors.textInverse,
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.space2),
        NineButton.smokedGlass(
          iconOnly: true,
          size: NineSize.sm,
          icon: Icon(
            state.isSatelliteLayer ? TablerIcons.map : TablerIcons.stack_2,
            size: 18,
          ),
          onPressed: () =>
              context.read<GpsBloc>().add(const ToggleGpsSatelliteLayerEvent()),
        ),
      ],
    );
  }

  Widget _buildTelemetrySheet(
    BuildContext context,
    GpsState state,
    GpsTelemetryEntity telemetry,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Text(
                      telemetry.address,
                      maxLines: 1,
                      style: AppTextStyles.labelLarge,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space1),
                  Text(
                    '${telemetry.latitude.toStringAsFixed(5)}, ${telemetry.longitude.toStringAsFixed(5)}',
                    style: AppTextStyles.mono.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.space2),
            NineButton.obsidian(
              iconOnly: true,
              size: NineSize.sm,
              icon: const Icon(TablerIcons.share, size: 18),
              onPressed: () => unawaited(
                showGpsShareLocationModal(
                  context: context,
                  activeShareLink: state.activeShareLink,
                  onCreateLink: (dur) => context
                      .read<GpsBloc>()
                      .add(CreateShareLocationEvent(dur)),
                  onRevokeLink: () => context
                      .read<GpsBloc>()
                      .add(const RevokeShareLocationEvent()),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.space4),
        Row(
          children: [
            Expanded(
              child: NineBentoMetricCard(
                label: 'Kecepatan',
                value: '${telemetry.speedKmh}',
                unit: 'km/j',
                subtitle: '${telemetry.satelliteCount} Satelit aktif',
                icon: TablerIcons.gauge,
              ),
            ),
            const SizedBox(width: AppSpacing.space3),
            Expanded(
              child: NineBentoMetricCard(
                label: 'Kuota SIM 4G',
                value: telemetry.quotaRemainingMb.toStringAsFixed(1),
                unit: 'MB',
                subtitle: 'Ketuk untuk rincian',
                icon: TablerIcons.wifi,
                tone: NineTone.info,
                onTap: () => unawaited(
                  showIotSimQuotaModal(
                    context: context,
                    deviceName: telemetry.deviceName,
                    serial: telemetry.serial,
                    remainingMb: telemetry.quotaRemainingMb,
                    totalMb: telemetry.quotaTotalMb,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.space4),
        const NineSectionHeader(title: 'AKSI CEPAT GPS'),
        const SizedBox(height: AppSpacing.space2),
        Row(
          children: [
            Expanded(
              child: NineCard(
                interactive: true,
                padding: NineCardPadding.sm,
                onTap: () => unawaited(context.push(RouteNames.iotGeofence)),
                child: Row(
                  children: [
                    const NineIconBox(
                      icon: Icon(TablerIcons.polygon),
                      size: NineSize.sm,
                    ),
                    const SizedBox(width: AppSpacing.space2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Geofence', style: AppTextStyles.labelMedium),
                          Text(
                            '${state.zones.length} Area Aktif',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.space3),
            Expanded(
              child: NineCard(
                interactive: true,
                padding: NineCardPadding.sm,
                onTap: () => unawaited(context.push(RouteNames.iotGpsPlayback)),
                child: Row(
                  children: [
                    const NineIconBox(
                      icon: Icon(TablerIcons.route),
                      tone: NineTone.info,
                      size: NineSize.sm,
                    ),
                    const SizedBox(width: AppSpacing.space2),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Rute Playback',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelMedium,
                          ),
                          Text(
                            '${state.trips.length} Riwayat Trip',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.space4),
        const NineSectionHeader(title: 'RIWAYAT TRIP TERBARU'),
        const SizedBox(height: AppSpacing.space2),
        for (var i = 0; i < state.trips.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.space2),
          NineCard(
            interactive: true,
            padding: NineCardPadding.sm,
            onTap: () {
              context.read<GpsBloc>().add(SelectPlaybackTripEvent(i));
              unawaited(context.push(RouteNames.iotGpsPlayback));
            },
            child: Row(
              children: [
                const NineIconBox(
                  icon: Icon(TablerIcons.history),
                  size: NineSize.sm,
                ),
                const SizedBox(width: AppSpacing.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${state.trips[i].dayLabel} • ${state.trips[i].startTimeLabel}',
                        style: AppTextStyles.labelMedium,
                      ),
                      Text(
                        '${state.trips[i].distanceKm.toStringAsFixed(1)} km • ${state.trips[i].durationMinutes} mnt • Maks ${state.trips[i].maxSpeedKmh} km/j',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  TablerIcons.chevron_right,
                  size: 16,
                  color: AppColors.textMuted,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _GpsZoneOverlayPainter extends CustomPainter {
  final List<GeofencePointEntity> points;

  const _GpsZoneOverlayPainter({required this.points});

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 3) return;
    final path = Path();
    for (var i = 0; i < points.length; i++) {
      final offset = Offset(points[i].x * size.width, points[i].y * size.height);
      if (i == 0) {
        path.moveTo(offset.dx, offset.dy);
      } else {
        path.lineTo(offset.dx, offset.dy);
      }
    }
    path.close();

    canvas
      ..drawPath(
        path,
        Paint()..color = AppColors.primary.withValues(alpha: 0.18),
      )
      ..drawPath(
        path,
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
  }

  @override
  bool shouldRepaint(covariant _GpsZoneOverlayPainter oldDelegate) =>
      oldDelegate.points != points;
}
