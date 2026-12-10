import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../smart_lighting/presentation/widgets/home_hero_led_card.dart';
import '../../domain/entities/home_cockpit_entity.dart';
import '../blocs/home_bloc.dart';
import '../blocs/home_event.dart';
import '../blocs/home_state.dart';
import '../utils/home_formatters.dart';

/// V1 Dual-Material Cockpit Hero Stage (`NineCockpitStage`) supporting:
/// GPS Tracker, Dashcam 4K, Smart Lamp LED, and Empty Onboarding (`home-empty`).
///
/// Adheres to Agents.md K2: solid obsidian HUD surfaces with zero BackdropFilter.
class HomeCockpitHero extends StatelessWidget {
  final HomeState state;
  final Widget bottomSheetChild;

  const HomeCockpitHero({
    super.key,
    required this.state,
    required this.bottomSheetChild,
  });

  @override
  Widget build(BuildContext context) {
    final summary = state.summary;
    final vehicle = state.activeVehicle;
    final device = state.selectedHeroDevice;

    final Widget stageContent = switch (device) {
      HomeHeroDevice.gps => _GpsHeroStage(
          snapshot: summary?.gpsSnapshot,
          vehicle: vehicle,
          isRefreshing: state.isRefreshingGps,
        ),
      HomeHeroDevice.dashcam => _DashcamHeroStage(
          snapshot: summary?.dashcamSnapshot,
        ),
      HomeHeroDevice.smartLed => const _LedHeroStage(),
      HomeHeroDevice.empty => const _EmptyHeroStage(),
    };

    return NineCockpitStage(
      stageHeight: device == HomeHeroDevice.smartLed ? 430.0 : 368.0,
      sheetOverlap: 28,
      stageContent: stageContent,
      topBar: _HeroTopBar(
        vehicle: vehicle,
        vehicles: summary?.vehicles ?? const [],
        selectedDevice: device,
      ),
      bottomSheetChild: bottomSheetChild,
    );
  }
}

class _HeroTopBar extends StatelessWidget {
  final HomeVehicleEntity? vehicle;
  final List<HomeVehicleEntity> vehicles;
  final HomeHeroDevice selectedDevice;

  const _HeroTopBar({
    required this.vehicle,
    required this.vehicles,
    required this.selectedDevice,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: _HudPillButton(
              icon: vehicle?.category == HomeVehicleCategory.motorcycle
                  ? TablerIcons.motorbike
                  : TablerIcons.car,
              label: vehicle?.name ?? 'Pilih Kendaraan',
              onTap: () => _openVehiclePicker(context),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.space2),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: _HudPillButton(
              icon: _deviceIcon(selectedDevice),
              label: _deviceLabel(selectedDevice),
              onTap: () => _openDevicePicker(context),
            ),
          ),
        ),
      ],
    );
  }

  void _openVehiclePicker(BuildContext context) {
    unawaited(HapticFeedback.lightImpact());
    final bloc = context.read<HomeBloc>();
    unawaited(
      NineBottomSheet.show<void>(
        context: context,
        title: 'Pilih Kendaraan Aktif',
        child: _VehiclePickerContent(
          vehicles: vehicles,
          activeVehicleId: vehicle?.id,
          onSelect: (id) {
            bloc.add(SelectHomeVehicleEvent(id));
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  void _openDevicePicker(BuildContext context) {
    unawaited(HapticFeedback.lightImpact());
    final bloc = context.read<HomeBloc>();
    unawaited(
      NineBottomSheet.show<void>(
        context: context,
        title: 'Pilih Perangkat Kokpit',
        child: _DevicePickerContent(
          vehicle: vehicle,
          selectedDevice: selectedDevice,
          onSelect: (device) {
            bloc.add(SelectHomeHeroDeviceEvent(device));
            Navigator.of(context).pop();
          },
        ),
      ),
    );
  }

  IconData _deviceIcon(HomeHeroDevice device) => switch (device) {
        HomeHeroDevice.gps => TablerIcons.map_pin,
        HomeHeroDevice.dashcam => TablerIcons.camera,
        HomeHeroDevice.smartLed => TablerIcons.bulb,
        HomeHeroDevice.empty => TablerIcons.qrcode,
      };

  String _deviceLabel(HomeHeroDevice device) => switch (device) {
        HomeHeroDevice.gps => 'GPS Tracker',
        HomeHeroDevice.dashcam => 'Dashcam 4K',
        HomeHeroDevice.smartLed => 'Smart Lamp',
        HomeHeroDevice.empty => 'Tautkan IoT',
      };
}

class _HudPillButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _HudPillButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return NineSpringTap(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 40),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.obsidian.withValues(alpha: 0.92),
          borderRadius: AppRadius.pillRadius,
          border: Border.all(color: AppColors.textInverse.withValues(alpha: 0.16)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: AppColors.primary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelMedium.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textInverse,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              TablerIcons.chevron_down,
              size: 13,
              color: AppColors.textInverse.withValues(alpha: 0.75),
            ),
          ],
        ),
      ),
    );
  }
}

class _GpsHeroStage extends StatelessWidget {
  final HomeGpsSnapshotEntity? snapshot;
  final HomeVehicleEntity? vehicle;
  final bool isRefreshing;

  const _GpsHeroStage({
    required this.snapshot,
    required this.vehicle,
    required this.isRefreshing,
  });

  @override
  Widget build(BuildContext context) {
    final address = snapshot?.address ?? 'Jl. Mayjen Sungkono No. 89, Surabaya';
    final updatedLabel = snapshot != null
        ? HomeFormatters.formatRelativeUpdate(snapshot!.lastUpdatedAt)
        : 'Diperbarui baru saja';

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/gps_map_view.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.obsidian),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.obsidian.withValues(alpha: 0.55),
                AppColors.obsidian.withValues(alpha: 0.15),
                AppColors.obsidian.withValues(alpha: 0.85),
              ],
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 36),
            child: NineRadarPulsePin(
              size: 62,
              animate: false,
              icon: Icon(
                vehicle?.category == HomeVehicleCategory.motorcycle
                    ? TablerIcons.motorbike
                    : TablerIcons.car,
                size: 18,
                color: AppColors.primary,
              ),
            ),
          ),
        ),
        Positioned(
          left: AppSpacing.screenGutter,
          right: AppSpacing.screenGutter,
          bottom: 40,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.obsidian.withValues(alpha: 0.92),
                  borderRadius: AppRadius.mdRadius,
                  border: Border.all(
                    color: AppColors.textInverse.withValues(alpha: 0.12),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(TablerIcons.map_pin, size: 14, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textInverse,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      snapshot?.isParked == false ? '${snapshot!.speedKmh} km/j' : 'Parkir',
                      style: AppTextStyles.mono.copyWith(
                        fontSize: 10,
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.space2),
              Row(
                children: [
                  _SolidHudIconButton(
                    icon: TablerIcons.share,
                    tooltip: 'Bagikan lokasi realtime',
                    onTap: () => _notify(context, 'Tautan lokasi realtime siap dibagikan'),
                  ),
                  const SizedBox(width: AppSpacing.space2),
                  Expanded(
                    child: NineSpringTap(
                      onTap: () {
                        unawaited(HapticFeedback.lightImpact());
                        context.read<HomeBloc>().add(const RefreshHomeGpsEvent());
                      },
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: AppColors.obsidian.withValues(alpha: 0.92),
                          borderRadius: AppRadius.squircleRadius,
                          border: Border.all(
                            color: AppColors.textInverse.withValues(alpha: 0.16),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              TablerIcons.refresh,
                              size: 16,
                              color: isRefreshing ? AppColors.primary : AppColors.textInverse,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isRefreshing ? 'Memperbarui GPS...' : updatedLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textInverse,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space2),
                  _SolidHudIconButton(
                    icon: TablerIcons.current_location,
                    tooltip: 'Pusatkan peta',
                    isPrimary: true,
                    onTap: () {
                      unawaited(HapticFeedback.lightImpact());
                      context.read<HomeBloc>().add(const RefreshHomeGpsEvent());
                      _notify(context, 'Peta dipusatkan ke posisi kendaraan');
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DashcamHeroStage extends StatelessWidget {
  final HomeDashcamSnapshotEntity? snapshot;

  const _DashcamHeroStage({required this.snapshot});

  @override
  Widget build(BuildContext context) {
    final isRear = snapshot?.isRearCamera ?? false;
    final isStreaming = snapshot?.isStreaming ?? true;
    final usedGb = snapshot?.storageUsedGb ?? 86.4;
    final totalGb = snapshot?.storageTotalGb ?? 128.0;
    final ratio = snapshot?.storageRatio ?? 0.68;

    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          'assets/images/dashcam_car_stream.jpg',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.obsidian),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.obsidian.withValues(alpha: 0.55),
                AppColors.obsidian.withValues(alpha: 0.2),
                AppColors.obsidian.withValues(alpha: 0.9),
              ],
            ),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 44),
            child: NineSpringTap(
              onTap: () {
                unawaited(HapticFeedback.lightImpact());
                context.read<HomeBloc>().add(const ToggleDashcamStreamEvent());
              },
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.obsidian.withValues(alpha: 0.92),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isStreaming ? AppColors.primary : AppColors.textInverse,
                    width: 1.5,
                  ),
                ),
                child: Icon(
                  isStreaming ? TablerIcons.player_pause : TablerIcons.player_play,
                  color: isStreaming ? AppColors.primary : AppColors.textInverse,
                  size: 22,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: AppSpacing.screenGutter,
          right: AppSpacing.screenGutter,
          bottom: 40,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.obsidian.withValues(alpha: 0.92),
                  borderRadius: AppRadius.mdRadius,
                  border: Border.all(
                    color: AppColors.textInverse.withValues(alpha: 0.14),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(TablerIcons.database, size: 13, color: AppColors.primary),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'MicroSD: ${HomeFormatters.formatStorage(usedGb, totalGb)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.textInverse,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          isRear ? 'Kamera Belakang' : 'Kamera Depan',
                          style: AppTextStyles.mono.copyWith(
                            fontSize: 10,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: AppRadius.pillRadius,
                      child: LinearProgressIndicator(
                        value: ratio,
                        minHeight: 4,
                        backgroundColor: AppColors.obsidianSurface,
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.space2),
              Row(
                children: [
                  Expanded(
                    child: NineButton.obsidian(
                      text: 'Galeri Klip',
                      size: NineSize.sm,
                      leadingIcon: const Icon(
                        TablerIcons.folder,
                        size: 16,
                        color: AppColors.textInverse,
                      ),
                      onPressed: () {
                        unawaited(HapticFeedback.lightImpact());
                        final router = GoRouter.maybeOf(context);
                        if (router != null) {
                          router.go(RouteNames.accessories);
                        } else {
                          _notify(context, 'Membuka Galeri Klip MicroSD 4K...');
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space2),
                  Expanded(
                    child: NineButton(
                      text: 'Ganti Kamera',
                      size: NineSize.sm,
                      leadingIcon: const Icon(
                        TablerIcons.camera_rotate,
                        size: 16,
                        color: AppColors.obsidian,
                      ),
                      onPressed: () {
                        unawaited(HapticFeedback.lightImpact());
                        context.read<HomeBloc>().add(const ToggleDashcamCameraEvent());
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LedHeroStage extends StatelessWidget {
  const _LedHeroStage();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: AppColors.obsidian,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.screenGutter,
            56,
            AppSpacing.screenGutter,
            34,
          ),
          child: SingleChildScrollView(
            child: HomeHeroLedCard(),
          ),
        ),
      ),
    );
  }
}

class _EmptyHeroStage extends StatelessWidget {
  const _EmptyHeroStage();

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.obsidian,
      child: SafeArea(
        bottom: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.space5,
              52,
              AppSpacing.space5,
              40,
            ),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.space5),
              decoration: BoxDecoration(
                color: AppColors.obsidianSurface,
                borderRadius: AppRadius.cardRadius,
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.7),
                  width: 1.5,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      TablerIcons.qrcode,
                      size: 24,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space3),
                  Text(
                    'Belum Ada Aksesoris Tertaut',
                    textAlign: TextAlign.center,
                    style: AppTextStyles.h3.copyWith(
                      fontSize: 15,
                      color: AppColors.textInverse,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Tautkan Dashcam 4K, Smart LED, atau GPS Tracker untuk mengaktifkan telemetri cerdas.',
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textInverse.withValues(alpha: 0.75),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space4),
                  Row(
                    children: [
                      Expanded(
                        child: NineButton(
                          text: 'Tautkan Perangkat',
                          size: NineSize.sm,
                          leadingIcon: const Icon(
                            TablerIcons.plus,
                            size: 16,
                            color: AppColors.obsidian,
                          ),
                          onPressed: () {
                            unawaited(HapticFeedback.lightImpact());
                            final router = GoRouter.maybeOf(context);
                            if (router != null) {
                              router.go(RouteNames.accessories);
                            } else {
                              _notify(context, 'Membuka wizard pairing perangkat...');
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.space2),
                      Expanded(
                        child: NineButton.obsidian(
                          text: 'Belanja Mall',
                          size: NineSize.sm,
                          onPressed: () {
                            unawaited(HapticFeedback.lightImpact());
                            GoRouter.maybeOf(context)?.go(RouteNames.mall);
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SolidHudIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool isPrimary;

  const _SolidHudIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: tooltip,
      child: NineSpringTap(
        onTap: onTap,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: isPrimary
                ? AppColors.primary
                : AppColors.obsidian.withValues(alpha: 0.92),
            borderRadius: AppRadius.squircleRadius,
            border: isPrimary
                ? null
                : Border.all(color: AppColors.textInverse.withValues(alpha: 0.16)),
          ),
          child: Icon(
            icon,
            size: 18,
            color: isPrimary ? AppColors.obsidian : AppColors.textInverse,
          ),
        ),
      ),
    );
  }
}

class _VehiclePickerContent extends StatelessWidget {
  final List<HomeVehicleEntity> vehicles;
  final String? activeVehicleId;
  final ValueChanged<String> onSelect;

  const _VehiclePickerContent({
    required this.vehicles,
    required this.activeVehicleId,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: vehicles.map((vehicle) {
        final isSelected = vehicle.id == activeVehicleId;
        final suffix = vehicle.hasAnyAccessory ? 'IoT Siap' : 'Belum IoT';
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.space2),
          child: NineRadioSelectionTile(
            title: vehicle.name,
            subtitle:
                '${vehicle.plateNumber} • ${HomeFormatters.formatKm(vehicle.odometerKm)} • $suffix',
            leading: Icon(
              vehicle.category == HomeVehicleCategory.motorcycle
                  ? TablerIcons.motorbike
                  : TablerIcons.car,
              size: 18,
              color: isSelected ? AppColors.primaryDark : AppColors.textPrimary,
            ),
            selected: isSelected,
            onTap: () => onSelect(vehicle.id),
          ),
        );
      }).toList(),
    );
  }
}

class _DevicePickerContent extends StatelessWidget {
  final HomeVehicleEntity? vehicle;
  final HomeHeroDevice selectedDevice;
  final ValueChanged<HomeHeroDevice> onSelect;

  const _DevicePickerContent({
    required this.vehicle,
    required this.selectedDevice,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        NineRadioSelectionTile(
          title: 'GPS Tracker 4G',
          subtitle: 'Pelacakan lokasi & geofence realtime',
          leading: const Icon(TablerIcons.map_pin, size: 18, color: AppColors.primaryDark),
          selected: selectedDevice == HomeHeroDevice.gps,
          onTap: () => onSelect(HomeHeroDevice.gps),
        ),
        const SizedBox(height: AppSpacing.space2),
        NineRadioSelectionTile(
          title: 'Dashcam 4K',
          subtitle: vehicle?.dashcamUuid != null
              ? 'UUID: ${vehicle!.dashcamUuid}'
              : 'Live streaming & galeri MicroSD',
          leading: const Icon(TablerIcons.camera, size: 18, color: AppColors.infoText),
          selected: selectedDevice == HomeHeroDevice.dashcam,
          onTap: () => onSelect(HomeHeroDevice.dashcam),
        ),
        const SizedBox(height: AppSpacing.space2),
        NineRadioSelectionTile(
          title: 'Smart Lamp BLE',
          subtitle: vehicle?.smartLedMac != null
              ? 'MAC: ${vehicle!.smartLedMac}'
              : 'Kontrol warna RGB & Running Text',
          leading: const Icon(TablerIcons.bulb, size: 18, color: AppColors.warningText),
          selected: selectedDevice == HomeHeroDevice.smartLed,
          onTap: () => onSelect(HomeHeroDevice.smartLed),
        ),
        const SizedBox(height: AppSpacing.space3),
        NineDashedActionTile(
          title: 'Hubungkan Aksesoris Baru',
          subtitle: 'Lihat mode onboarding & pairing perangkat IoT',
          icon: TablerIcons.plus,
          onTap: () => onSelect(HomeHeroDevice.empty),
        ),
      ],
    );
  }
}

void _notify(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
