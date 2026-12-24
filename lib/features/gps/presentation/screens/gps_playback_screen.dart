import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/controls/filter_pill.dart';
import '../../../../shared/widgets/layout/light_status_bar.dart';
import '../../domain/entities/gps_entities.dart';
import '../blocs/gps_bloc.dart';

/// SCR-18B: GPS Route Playback Replay (`/iot/gps/playback`).
class GpsPlaybackScreen extends StatefulWidget {
  const GpsPlaybackScreen({super.key});

  @override
  State<GpsPlaybackScreen> createState() => _GpsPlaybackScreenState();
}

class _GpsPlaybackScreenState extends State<GpsPlaybackScreen> {
  Timer? _replayTimer;

  @override
  void dispose() {
    _replayTimer?.cancel();
    super.dispose();
  }

  void _syncTimer(GpsState state) {
    _replayTimer?.cancel();
    if (!state.isPlayingPlayback) return;
    _replayTimer = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (!mounted) return;
      final bloc = context.read<GpsBloc>();
      final next = bloc.state.playbackProgress + (0.04 * bloc.state.playbackSpeed);
      if (next >= 1.0) {
        bloc
          ..add(const ScrubPlaybackProgressEvent(1))
          ..add(const TogglePlaybackPlayEvent());
      } else {
        bloc.add(ScrubPlaybackProgressEvent(next));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<GpsBloc, GpsState>(
      listenWhen: (prev, curr) =>
          prev.isPlayingPlayback != curr.isPlayingPlayback ||
          prev.playbackSpeed != curr.playbackSpeed,
      listener: (_, state) => _syncTimer(state),
      builder: (context, state) {
        final trip = state.activeTrip;
        final waypoint = state.currentPlaybackWaypoint;

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SingleChildScrollView(
            child: Column(
              children: [
                _buildRouteCanvas(context, state, trip, waypoint),
                NineCurvedSheetContainer(
                  child: _buildPlaybackControls(context, state, trip),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRouteCanvas(
    BuildContext context,
    GpsState state,
    GpsTripHistoryEntity? trip,
    GpsTripWaypointEntity? waypoint,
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
            Image.asset('assets/images/gps_map_view.jpg', fit: BoxFit.cover),
            if (trip != null)
              CustomPaint(
                painter: _PlaybackRoutePainter(
                  waypoints: trip.waypoints,
                  progress: state.playbackProgress,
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
                    Row(
                      children: [
                        NineBackButton.glass(
                          onPressed: () =>
                              unawaited(Navigator.of(context).maybePop()),
                        ),
                        const SizedBox(width: AppSpacing.space2),
                        Expanded(
                          child: Container(
                            height: 44,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.space3,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.obsidian.withValues(alpha: 0.88),
                              borderRadius: AppRadius.squircleRadius,
                              border: Border.all(
                                color: AppColors.textInverse
                                    .withValues(alpha: 0.18),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Rute Playback',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.labelMedium.copyWith(
                                    color: AppColors.textInverse,
                                  ),
                                ),
                                Text(
                                  trip != null
                                      ? '${trip.dayLabel} • ${trip.startTimeLabel}'
                                      : 'Pilih riwayat trip',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.caption.copyWith(
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (waypoint != null)
                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacing.space3,
                                vertical: AppSpacing.space2,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.obsidian.withValues(alpha: 0.88),
                                borderRadius: AppRadius.pillRadius,
                              ),
                              child: SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                physics: const BouncingScrollPhysics(),
                                child: Text(
                                  '${waypoint.roadName} • ${waypoint.timeLabel}',
                                  maxLines: 1,
                                  style: AppTextStyles.labelSmall.copyWith(
                                    color: AppColors.textInverse,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.space2),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.space3,
                              vertical: AppSpacing.space2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.obsidian.withValues(alpha: 0.9),
                              borderRadius: AppRadius.pillRadius,
                            ),
                            child: Text(
                              '${waypoint.speedKmh} km/j',
                              style: AppTextStyles.mono.copyWith(
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildPlaybackControls(
    BuildContext context,
    GpsState state,
    GpsTripHistoryEntity? trip,
  ) {
    if (trip == null) {
      return const NineEmptyState(
        title: 'Belum Ada Riwayat Perjalanan',
        description: 'Riwayat rute GPS kendaraan Anda akan tampil di sini.',
        icon: NineIconBox(icon: Icon(TablerIcons.route), size: NineSize.xl),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: List.generate(state.trips.length, (idx) {
              final t = state.trips[idx];
              final selected = idx == state.selectedTripIndex;
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.space2),
                child: FilterPill(
                  label: '${t.dayLabel} • ${t.distanceKm.toStringAsFixed(1)} km',
                  selected: selected,
                  onTap: () => context
                      .read<GpsBloc>()
                      .add(SelectPlaybackTripEvent(idx)),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: AppSpacing.space4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(trip.startTimeLabel, style: AppTextStyles.mono),
            Text(
              '${(state.playbackProgress * 100).round()}% Rute',
              style: AppTextStyles.labelMedium,
            ),
            Text(trip.endTimeLabel, style: AppTextStyles.mono),
          ],
        ),
        Slider(
          value: state.playbackProgress,
          activeColor: AppColors.primary,
          inactiveColor: AppColors.border,
          onChanged: (val) => context
              .read<GpsBloc>()
              .add(ScrubPlaybackProgressEvent(val)),
        ),
        const SizedBox(height: AppSpacing.space2),
        Row(
          children: [
            NineButton.obsidian(
              iconOnly: true,
              size: NineSize.sm,
              icon: Icon(
                state.isPlayingPlayback
                    ? TablerIcons.player_pause_filled
                    : TablerIcons.player_play_filled,
                size: 18,
              ),
              onPressed: () =>
                  context.read<GpsBloc>().add(const TogglePlaybackPlayEvent()),
            ),
            const SizedBox(width: AppSpacing.space2),
            NineButton.obsidian(
              text: '${state.playbackSpeed}x',
              size: NineSize.sm,
              onPressed: () =>
                  context.read<GpsBloc>().add(const CyclePlaybackSpeedEvent()),
            ),
            const SizedBox(width: AppSpacing.space2),
            NineButton(
              iconOnly: true,
              size: NineSize.sm,
              variant: NineButtonVariant.secondary,
              icon: const Icon(TablerIcons.rotate_clockwise, size: 18),
              onPressed: () =>
                  context.read<GpsBloc>().add(const ResetPlaybackEvent()),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.space4),
        NineStatMiniGrid(
          items: [
            NineStatItem(
              label: 'Jarak',
              value: trip.distanceKm.toStringAsFixed(1),
              unit: 'km',
              icon: TablerIcons.route,
            ),
            NineStatItem(
              label: 'Durasi',
              value: '${trip.durationMinutes}',
              unit: 'mnt',
              icon: TablerIcons.clock,
            ),
            NineStatItem(
              label: 'Kecepatan Maks',
              value: '${trip.maxSpeedKmh}',
              unit: 'km/j',
              icon: TablerIcons.gauge,
              valueColor: AppColors.successText,
            ),
          ],
        ),
      ],
    );
  }
}

class _PlaybackRoutePainter extends CustomPainter {
  final List<GpsTripWaypointEntity> waypoints;
  final double progress;

  const _PlaybackRoutePainter({
    required this.waypoints,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (waypoints.length < 2) return;

    final offsets = waypoints
        .map((w) => Offset(w.x * size.width, w.y * size.height))
        .toList();

    for (var i = 0; i < offsets.length - 1; i++) {
      final speed = waypoints[i + 1].speedKmh;
      final segColor = speed >= 70
          ? AppColors.danger
          : speed >= 35
              ? AppColors.primary
              : AppColors.warning;
      canvas.drawLine(
        offsets[i],
        offsets[i + 1],
        Paint()
          ..color = segColor
          ..strokeWidth = 4
          ..strokeCap = StrokeCap.round,
      );
    }

    final idx = (progress.clamp(0.0, 1.0) * (offsets.length - 1)).round();
    final activePoint = offsets[idx];
    canvas
      ..drawCircle(activePoint, 10, Paint()..color = AppColors.obsidian)
      ..drawCircle(
        activePoint,
        10,
        Paint()
          ..color = AppColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
  }

  @override
  bool shouldRepaint(covariant _PlaybackRoutePainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.waypoints != waypoints;
}
