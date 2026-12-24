import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/controls/filter_pill.dart';
import '../../../../shared/widgets/hero/hero_hud.dart';
import '../../../../shared/widgets/lighting/nine_color_swatch_rail.dart';
import '../../../../shared/widgets/lighting/nine_color_wheel.dart';
import '../../../../shared/widgets/lighting/nine_vertical_dimmer.dart';
import '../../domain/entities/led_device_entity.dart';
import '../../domain/entities/led_rgb_color.dart';
import '../blocs/smart_lighting_bloc.dart';
import '../blocs/smart_lighting_event.dart';
import '../blocs/smart_lighting_state.dart';
import 'smart_lamp_modals.dart';

/// Smart Lamp preview on Home: colour, brightness, mode and power without leaving the
/// page. The panel opens the full studio.
class HomeHeroLedCard extends StatefulWidget {
  const HomeHeroLedCard({super.key});

  @override
  State<HomeHeroLedCard> createState() => _HomeHeroLedCardState();
}

class _HomeHeroLedCardState extends State<HomeHeroLedCard> {
  /// Room for the vehicle and device pills of the stage.
  static const _topBarHeight = 68.0;
  static const _controlsHeight = 156.0;

  static const _swatches = {
    'Putih 6000K': Color(0xFFFFFFFF),
    'Amber Sein': Color(0xFFFFB800),
    'Nine Lime': AppColors.primary,
    'Merah Stop': AppColors.danger,
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bloc = context.read<SmartLightingBloc>();
      if (bloc.state.availableDevices.length <= 1) bloc.add(const InitSmartLightingEvent());
    });
  }

  void _selectCategory(SmartLightingState state, LedDeviceCategory category) {
    bool matches(LedDeviceEntity d) =>
        category == LedDeviceCategory.nineSpecific ? d.isNineSpecific : d.isUniversal;
    if (matches(state.lampState.activeDevice)) return;
    final bloc = context.read<SmartLightingBloc>();
    final device = state.availableDevices.where(matches).firstOrNull;
    // Nothing of this kind is known yet: let the customer search for one.
    if (device == null) return showDeviceManagerSheet(context, bloc);
    bloc.add(ConnectLedDeviceEvent(device.id));
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SmartLightingBloc, SmartLightingState>(
      builder: (context, state) {
        final bloc = context.read<SmartLightingBloc>();
        final lamp = state.lampState;
        final device = lamp.activeDevice;
        final color = Color(lamp.color.toArgbInt());
        final brightness = (lamp.brightness / 255).clamp(0.0, 1.0);
        final mode = device.isUniversal ? 'RGB' : lamp.activeMode.label;

        void setColor(Color c) {
          final argb = c.toARGB32();
          bloc.add(ChangeLampColorEvent(
            LedRgbColor(argb >> 16 & 0xFF, argb >> 8 & 0xFF, argb & 0xFF),
          ));
        }

        return HeroStage(
          background: _Glow(color: lamp.isPowerOn ? color : null),
          center: SafeArea(
            bottom: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, _topBarHeight, 16, 0),
                child: SizedBox(
                  height: _controlsHeight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      spacing: 24,
                      children: [
                        NineColorSwatchRail(
                          colors: _swatches.values.toList(),
                          tooltips: _swatches.keys.toList(),
                          selectedColor: color,
                          onSelect: (c) {
                            unawaited(HapticFeedback.selectionClick());
                            setColor(c);
                          },
                        ),
                        NineColorWheel(selectedColor: color, onColorChanged: setColor, size: 152),
                        NineVerticalDimmer(
                          value: brightness,
                          onChanged: (v) => bloc.add(
                            ChangeLampBrightnessEvent((v * 255).round().clamp(0, 255)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          leading: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              spacing: 8,
              children: [
                for (final (category, label) in const [
                  (LedDeviceCategory.nineSpecific, 'Khusus Nine'),
                  (LedDeviceCategory.universal, 'Universal'),
                ])
                  FilterPill(
                    label: label,
                    onDark: true,
                    selected: (category == LedDeviceCategory.universal) == device.isUniversal,
                    onTap: () => _selectCategory(state, category),
                  ),
              ],
            ),
          ),
          actions: [
            HeroHudButton(
              icon: device.isUniversal ? TablerIcons.palette : TablerIcons.adjustments_horizontal,
              tooltip: device.isUniversal ? 'Pilih warna' : 'Pilih mode',
              onTap: () {
                unawaited(HapticFeedback.lightImpact());
                device.isUniversal
                    ? showColorPickerSheet(context, bloc)
                    : showStoplampModeSheet(context, bloc);
              },
            ),
          ],
          panel: HeroPanel(
            icon: TablerIcons.bulb,
            title: device.name,
            subtitle: lamp.isPowerOn
                ? 'Menyala • ${(brightness * 100).round()}% • $mode'
                : 'Mati • $mode',
            onTap: () => unawaited(GoRouter.maybeOf(context)?.push(RouteNames.smartLampStudio)),
            trailing: HeroHudButton(
              icon: TablerIcons.power,
              tooltip: lamp.isPowerOn ? 'Matikan lampu' : 'Nyalakan lampu',
              isActive: lamp.isPowerOn,
              onTap: () {
                unawaited(HapticFeedback.mediumImpact());
                bloc.add(const ToggleLampPowerEvent());
              },
            ),
          ),
        );
      },
    );
  }
}

/// Soft light in the lamp colour behind the controls; plain while the lamp is off.
class _Glow extends StatelessWidget {
  final Color? color;

  const _Glow({required this.color});

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: AppColors.obsidian,
          gradient: RadialGradient(
            center: const Alignment(0, -0.25),
            radius: 0.8,
            colors: [
              Color.lerp(AppColors.obsidian, color ?? AppColors.obsidian, 0.32)!,
              AppColors.obsidian,
            ],
          ),
        ),
      );
}
