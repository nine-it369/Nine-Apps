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
import '../../../accessories/presentation/widgets/iot_modals.dart';
import '../../domain/entities/dashcam_entities.dart';
import '../blocs/dashcam_bloc.dart';

/// SCR-19: Nine Dashcam 4K Live Stream & Clip Gallery (`/iot/dashcam`).
class DashcamDetailScreen extends StatelessWidget {
  const DashcamDetailScreen({super.key});

  String _categoryLabel(DashcamClipCategory cat) {
    switch (cat) {
      case DashcamClipCategory.all:
        return 'Semua';
      case DashcamClipCategory.screenshot:
        return 'Screenshot';
      case DashcamClipCategory.emergency:
        return 'Darurat';
      case DashcamClipCategory.parking:
        return 'Parkir';
      case DashcamClipCategory.trip:
        return 'Perjalanan';
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DashcamBloc, DashcamState>(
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
        if (state.status == DashcamLoadStatus.loading && state.device == null) {
          return const Scaffold(
            backgroundColor: AppColors.canvas,
            body: NineScreenLoading(
              message: 'Menghubungkan ke Nine Dashcam 4K...',
            ),
          );
        }

        if (state.status == DashcamLoadStatus.error && state.device == null) {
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
                      title: 'Dashcam Belum Tersedia',
                      message: state.errorMessage ??
                          'Layanan Dashcam 4K belum terhubung.',
                      onRetry: () => context
                          .read<DashcamBloc>()
                          .add(const LoadDashcamEvent()),
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          );
        }

        final device = state.device;
        if (device == null) return const SizedBox.shrink();

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SingleChildScrollView(
            child: Column(
              children: [
                _buildLiveCameraStage(context, state, device),
                NineCurvedSheetContainer(
                  child: _buildSheetContent(context, state, device),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLiveCameraStage(
    BuildContext context,
    DashcamState state,
    DashcamStatusEntity device,
  ) {
    final angleText = state.activeAngle == DashcamCameraAngle.front
        ? 'Kamera Depan 4K'
        : 'Kamera Belakang 1080p';

    return LightStatusBar(
      child: SizedBox(
        height: 300,
        width: double.infinity,
        child: ColoredBox(
        color: NineColors.stageDark,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Opacity(
              opacity: state.isStreaming ? 0.94 : 0.45,
              child: Transform.flip(
                flipX: state.activeAngle == DashcamCameraAngle.rear,
                child: Image.asset(
                  'assets/images/dashcam_car_stream.jpg',
                  fit: BoxFit.cover,
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    AppColors.obsidian.withValues(alpha: 0.72),
                    AppColors.obsidian.withValues(alpha: 0.15),
                    AppColors.obsidian.withValues(alpha: 0.8),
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
                            child: Row(
                              children: [
                                const Icon(
                                  TablerIcons.video,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: AppSpacing.space2),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        device.vehicleName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style:
                                            AppTextStyles.labelMedium.copyWith(
                                          color: AppColors.textInverse,
                                        ),
                                      ),
                                      Text(
                                        '${state.isStreaming ? 'LIVE' : 'JEDA'} • $angleText',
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
                        const SizedBox(width: AppSpacing.space2),
                        NineButton.smokedGlass(
                          iconOnly: true,
                          size: NineSize.sm,
                          icon: const Icon(TablerIcons.shield_lock, size: 18),
                          onPressed: () => unawaited(
                            showDashcamPrivacyModal(
                              context: context,
                              audioMuted: device.privacyAudioMuted,
                              gpsStampHidden: device.privacyGpsStampHidden,
                              parkingGuardEnabled: device.parkingGuardEnabled,
                              onAudioMutedChanged: (v) =>
                                  context.read<DashcamBloc>().add(
                                        UpdateDashcamPrivacyEvent(
                                          audioMuted: v,
                                        ),
                                      ),
                              onGpsStampHiddenChanged: (v) =>
                                  context.read<DashcamBloc>().add(
                                        UpdateDashcamPrivacyEvent(
                                          gpsStampHidden: v,
                                        ),
                                      ),
                              onParkingGuardChanged: (v) =>
                                  context.read<DashcamBloc>().add(
                                        UpdateDashcamPrivacyEvent(
                                          parkingGuardEnabled: v,
                                        ),
                                      ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    NineButton.smokedGlass(
                      iconOnly: true,
                      size: NineSize.lg,
                      icon: Icon(
                        state.isStreaming
                            ? TablerIcons.player_pause_filled
                            : TablerIcons.player_play_filled,
                        size: 22,
                      ),
                      onPressed: () => context
                          .read<DashcamBloc>()
                          .add(const ToggleDashcamLiveStreamEvent()),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            NineButton.smokedGlass(
                              iconOnly: true,
                              size: NineSize.sm,
                              icon: const Icon(TablerIcons.camera, size: 18),
                              onPressed: () => context
                                  .read<DashcamBloc>()
                                  .add(const CaptureDashcamSnapshotEvent()),
                            ),
                            const SizedBox(width: AppSpacing.space2),
                            NineButton.smokedGlass(
                              text: state.activeAngle ==
                                      DashcamCameraAngle.front
                                  ? 'Depan'
                                  : 'Belakang',
                              size: NineSize.sm,
                              leadingIcon: const Icon(
                                TablerIcons.camera_rotate,
                                size: 16,
                              ),
                              onPressed: () => context
                                  .read<DashcamBloc>()
                                  .add(const SwitchDashcamCameraAngleEvent()),
                            ),
                          ],
                        ),
                        NineButton.smokedGlass(
                          iconOnly: true,
                          size: NineSize.sm,
                          icon: const Icon(TablerIcons.maximize, size: 18),
                          onPressed: () => unawaited(
                            showDashcamFullscreenViewer(
                              context: context,
                              title: '${device.deviceName} • $angleText',
                              imageAsset: 'assets/images/dashcam_car_stream.jpg',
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

  Widget _buildSheetContent(
    BuildContext context,
    DashcamState state,
    DashcamStatusEntity device,
  ) {
    final clips = state.filteredClips;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NineHealthProgressTile(
          label: 'Penyimpanan MicroSD',
          progress: device.storageUsedRatio,
          valueText:
              '${device.storageUsedGb.toStringAsFixed(1)} / ${device.storageTotalGb.toStringAsFixed(0)} GB',
          caption: 'Rekaman loop aktif • Timpa otomatis saat penuh',
        ),
        const SizedBox(height: AppSpacing.space3),
        Row(
          children: [
            Expanded(
              child: NineBentoMetricCard(
                label: 'Baterai Aki',
                value: '${device.batteryPercent}%',
                subtitle: 'Mode Parkir Aktif',
                icon: TablerIcons.battery_3,
                onTap: () => unawaited(
                  showIotBatteryModal(
                    context: context,
                    deviceName: device.deviceName,
                    batteryPercent: device.batteryPercent,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.space3),
            Expanded(
              child: NineBentoMetricCard(
                label: 'Kuota Cloud',
                value: (device.quotaRemainingMb / 1024).toStringAsFixed(1),
                unit: 'GB',
                subtitle: 'Ketuk untuk rincian',
                icon: TablerIcons.cloud,
                tone: NineTone.info,
                onTap: () => unawaited(
                  showIotSimQuotaModal(
                    context: context,
                    deviceName: device.deviceName,
                    serial: device.serial,
                    remainingMb: device.quotaRemainingMb,
                    totalMb: device.quotaTotalMb,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.space4),
        NineSectionHeader(
          title: 'GALERI REKAMAN (${clips.length})',
        ),
        const SizedBox(height: AppSpacing.space2),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: DashcamClipCategory.values.map((cat) {
              final selected = state.selectedFilter == cat;
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.space2),
                child: FilterPill(
                  label: _categoryLabel(cat),
                  selected: selected,
                  onTap: () => context
                      .read<DashcamBloc>()
                      .add(FilterDashcamClipsEvent(cat)),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: AppSpacing.space3),
        if (clips.isEmpty)
          const NineEmptyState(
            title: 'Belum Ada Rekaman di Kategori Ini',
            description: 'Klip dashcam dan snapshot Anda akan tampil di sini.',
            icon: NineIconBox(
              icon: Icon(TablerIcons.video_off),
              size: NineSize.lg,
            ),
          )
        else
          for (var i = 0; i < clips.length; i++) ...[
            if (i > 0) const SizedBox(height: AppSpacing.space2),
            NineMediaClipTile(
              title: clips[i].title,
              timestamp: clips[i].timestampLabel,
              durationText: clips[i].durationLabel,
              thumbnail: Image.asset(
                clips[i].thumbnailAsset,
                fit: BoxFit.cover,
              ),
              onTap: () => unawaited(
                showDashcamClipPlayerModal(
                  context: context,
                  title: clips[i].title,
                  timestamp: clips[i].timestampLabel,
                  durationLabel: clips[i].durationLabel,
                  thumbnailAsset: clips[i].thumbnailAsset,
                ),
              ),
              onDownloadTap: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Mengunduh "${clips[i].title}" (${clips[i].sizeMb.toStringAsFixed(1)} MB)...',
                    ),
                  ),
                );
              },
            ),
          ],
      ],
    );
  }
}
