import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/controls/art_dropdown.dart';
import '../../../../shared/widgets/hero/hero_hud.dart';
import '../../../../shared/widgets/layout/light_status_bar.dart';
import '../../../../shared/widgets/media/nine_art.dart';
import '../../../smart_lighting/presentation/widgets/home_hero_led_card.dart';
import '../../domain/entities/home_cockpit_entity.dart';
import '../blocs/home_bloc.dart';
import '../blocs/home_event.dart';
import '../blocs/home_state.dart';
import '../utils/home_formatters.dart';
import 'hero/dashcam_preview.dart';
import 'hero/gps_preview.dart';
import 'hero/no_device_preview.dart';

/// Dark stage at the top of Home with a live preview of one device of the vehicle.
class HomeCockpitHero extends StatelessWidget {
  final HomeState state;
  final HomeCockpitSummaryEntity summary;
  final Widget bottomSheetChild;

  const HomeCockpitHero({
    super.key,
    required this.state,
    required this.summary,
    required this.bottomSheetChild,
  });

  @override
  Widget build(BuildContext context) {
    final vehicle = summary.activeVehicle;
    final device = state.selectedHeroDevice;
    return NineCockpitStage(
      stageHeight: device == HomeHeroDevice.smartLed ? 440 : 400,
      sheetOverlap: HeroStage.sheetOverlap,
      stageContent: LightStatusBar(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          layoutBuilder: (current, previous) =>
              Stack(fit: StackFit.expand, children: [...previous, ?current]),
          child: KeyedSubtree(
            key: ValueKey(device),
            child: switch (device) {
              HomeHeroDevice.gps => GpsPreview(
                  gps: summary.gpsSnapshot,
                  vehicle: vehicle,
                  isRefreshing: state.isRefreshingGps,
                ),
              HomeHeroDevice.dashcam => DashcamPreview(dashcam: summary.dashcamSnapshot),
              HomeHeroDevice.smartLed => const HomeHeroLedCard(),
              HomeHeroDevice.empty => const NoDevicePreview(),
            },
          ),
        ),
      ),
      topBar: _HeroTopBar(
        vehicle: vehicle,
        vehicles: summary.vehicles,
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
    final bloc = context.read<HomeBloc>();
    final active = vehicle;
    return Row(
      children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: ArtDropdown(
              items: [
                for (final item in vehicles)
                  ArtDropdownItem(
                    art: _vehicleArt(item),
                    title: item.name,
                    subtitle: '${item.plateNumber} • ${HomeFormatters.formatKm(item.odometerKm)}'
                        ' • ${item.hasAnyAccessory ? 'IoT Siap' : 'Belum IoT'}',
                    selected: item.id == active?.id,
                    onTap: () => bloc.add(SelectHomeVehicleEvent(item.id)),
                  ),
              ],
              builder: (_, isOpen, toggle) => _HudPillButton(
                art: _vehicleArt(active),
                label: active?.name ?? 'Pilih Kendaraan',
                isOpen: isOpen,
                onTap: toggle,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.space2),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: ArtDropdown(
              alignEnd: true,
              items: [
                for (final device in _deviceOrder)
                  ArtDropdownItem(
                    art: _deviceArt(device),
                    title: _deviceTitle(device),
                    subtitle: _deviceHint(device),
                    selected: device == selectedDevice,
                    onTap: () => bloc.add(SelectHomeHeroDeviceEvent(device)),
                  ),
              ],
              builder: (_, isOpen, toggle) => _HudPillButton(
                art: _deviceArt(selectedDevice),
                label: _deviceLabel(selectedDevice),
                isOpen: isOpen,
                onTap: toggle,
              ),
            ),
          ),
        ),
      ],
    );
  }

  static const _deviceOrder = [
    HomeHeroDevice.gps,
    HomeHeroDevice.dashcam,
    HomeHeroDevice.smartLed,
    HomeHeroDevice.empty,
  ];

  static NineArt _vehicleArt(HomeVehicleEntity? vehicle) =>
      vehicle?.category == HomeVehicleCategory.motorcycle ? NineArt.motor : NineArt.car;

  static NineArt _deviceArt(HomeHeroDevice device) => switch (device) {
        HomeHeroDevice.gps => NineArt.gps,
        HomeHeroDevice.dashcam => NineArt.dashcam,
        HomeHeroDevice.smartLed => NineArt.lamp,
        HomeHeroDevice.empty => NineArt.link,
      };

  static String _deviceLabel(HomeHeroDevice device) => switch (device) {
        HomeHeroDevice.gps => 'GPS Tracker',
        HomeHeroDevice.dashcam => 'Dashcam 4K',
        HomeHeroDevice.smartLed => 'Smart Lamp',
        HomeHeroDevice.empty => 'Tautkan IoT',
      };

  static String _deviceTitle(HomeHeroDevice device) => switch (device) {
        HomeHeroDevice.gps => 'GPS Tracker 4G',
        HomeHeroDevice.dashcam => 'Dashcam 4K',
        HomeHeroDevice.smartLed => 'Smart Lamp BLE',
        HomeHeroDevice.empty => 'Hubungkan Aksesoris Baru',
      };

  String _deviceHint(HomeHeroDevice device) => switch (device) {
        HomeHeroDevice.gps => 'Lokasi & geofence realtime',
        HomeHeroDevice.dashcam => vehicle?.dashcamUuid ?? 'Live streaming & galeri',
        HomeHeroDevice.smartLed => vehicle?.smartLedMac ?? 'Warna RGB & running text',
        HomeHeroDevice.empty => 'Pasangkan perangkat IoT',
      };
}

class _HudPillButton extends StatelessWidget {
  final NineArt art;
  final String label;
  final bool isOpen;
  final VoidCallback onTap;

  const _HudPillButton({
    required this.art,
    required this.label,
    required this.isOpen,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      expanded: isOpen,
      child: NineSpringTap(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          decoration: BoxDecoration(
            color: AppColors.obsidian.withValues(alpha: 0.92),
            borderRadius: AppRadius.pillRadius,
            border: Border.all(
              color: isOpen
                  ? AppColors.primary
                  : AppColors.textInverse.withValues(alpha: 0.16),
              width: isOpen ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              NineArtImage(
                art,
                size: 18,
                color: art.accent ? AppColors.primary : AppColors.textInverse,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textInverse,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              AnimatedRotation(
                turns: isOpen ? 0.5 : 0,
                duration: const Duration(milliseconds: 180),
                child: Icon(
                  TablerIcons.chevron_down,
                  size: 14,
                  color: AppColors.textInverse.withValues(alpha: 0.72),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
