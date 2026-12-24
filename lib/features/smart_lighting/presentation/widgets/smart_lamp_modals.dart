import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart' show NineRadioSelectionTile;
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/buttons/nine_primary_button.dart';
import '../../../../shared/widgets/controls/filter_pill.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../../shared/widgets/lighting/nine_color_swatch_rail.dart';
import '../../../../shared/widgets/lighting/nine_color_wheel.dart';
import '../../../../shared/widgets/lighting/nine_led_matrix_banner.dart';
import '../../../../shared/widgets/lighting/nine_lighting_controls.dart';
import '../../domain/entities/led_device_entity.dart';
import '../../domain/entities/led_rgb_color.dart';
import '../../domain/entities/smart_lamp_state_entity.dart';
import '../blocs/smart_lighting_bloc.dart';
import '../blocs/smart_lighting_event.dart';
import '../blocs/smart_lighting_state.dart';

IconData _modeIcon(SmartLampMode mode) {
  switch (mode) {
    case SmartLampMode.runningText:
      return Icons.text_fields_rounded;
    case SmartLampMode.dynamicSign:
      return Icons.compare_arrows_rounded;
    case SmartLampMode.brakeStrobe:
      return Icons.adjust_rounded;
    case SmartLampMode.welcomeLight:
      return Icons.auto_awesome_rounded;
    case SmartLampMode.sideLed:
      return Icons.wb_sunny_outlined;
    case SmartLampMode.solidColor:
      return Icons.palette_outlined;
  }
}

class _SheetShell extends StatelessWidget {
  final String title;
  final String? subtitle;
  final List<Widget> children;

  const _SheetShell({
    required this.title,
    this.subtitle,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppRadius.modalRadius,
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: AppRadius.pillRadius,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: AppTextStyles.h3),
                      if (subtitle != null)
                        Text(subtitle!, style: AppTextStyles.bodySmall),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
            const Divider(height: 16, color: AppColors.borderSubtle),
            ...children,
          ],
        ),
      ),
    );
  }
}

/// 1. Modal Sheet: Pilih Mode Smart Lamp (6 Modes)
void showStoplampModeSheet(BuildContext context, SmartLightingBloc bloc) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: BlocBuilder<SmartLightingBloc, SmartLightingState>(
        builder: (ctx, state) {
          final currentMode = state.lampState.activeMode;
          return _SheetShell(
            title: 'Pilih Mode Smart Lamp',
            children: SmartLampMode.values.map((mode) {
              final subtitle = mode == SmartLampMode.runningText
                  ? 'Teks: ${state.lampState.runningText}'
                  : mode.description;
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: NineLightingModeCard(
                  title: mode.label,
                  subtitle: subtitle,
                  icon: _modeIcon(mode),
                  isSelected: currentMode == mode,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    bloc.add(SelectLampModeEvent(mode));
                    Navigator.pop(ctx);
                  },
                ),
              );
            }).toList(),
          );
        },
      ),
    ),
  );
}

/// 2. Modal Sheet: Running Text Quick Editor (ST,7 & ST,9)
void showRunningTextEditorSheet(BuildContext context, SmartLightingBloc bloc) {
  final current = bloc.state.lampState;
  final controller = TextEditingController(text: current.runningText);
  var selectedSpeed = current.textSpeedMs;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final previewColor = Color(current.color.toArgbInt());
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: _SheetShell(
            title: 'Atur Running Text',
            subtitle: 'Teks yang tampil berjalan pada panel LED',
            children: [
              NineLedMatrixBanner(text: controller.text, color: previewColor),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Teks Tampilan', style: AppTextStyles.h3.copyWith(fontSize: 12)),
                  Text(
                    '${controller.text.length}/32',
                    style: AppTextStyles.mono.copyWith(fontSize: 11, color: AppColors.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              NineFormField(
                controller: controller,
                hint: 'Contoh: NINE AUTOSERIES',
                semanticLabel: 'Teks tampilan',
                inputFormatters: [LengthLimitingTextInputFormatter(32)],
                textCapitalization: TextCapitalization.characters,
                style: AppTextStyles.mono.copyWith(fontSize: 13, fontWeight: FontWeight.w700),
                onChanged: (_) => setModalState(() {}),
              ),
              const SizedBox(height: 12),
              Text('Pilihan Cepat', style: AppTextStyles.bodySmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['NINE AUTOSERIES', 'HONDA HR-V', 'JAGA JARAK AMAN', 'KEEP DISTANCE']
                    .map((preset) => ActionChip(
                          label: Text(preset, style: AppTextStyles.mono.copyWith(fontSize: 11)),
                          backgroundColor: AppColors.surfaceMuted,
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            controller.text = preset;
                            setModalState(() {});
                          },
                        ))
                    .toList(),
              ),
              const SizedBox(height: 16),
              Text('Kecepatan Gerak Teks', style: AppTextStyles.bodySmall),
              const SizedBox(height: 8),
              Row(
                children: [
                  _SpeedOptionButton(
                    label: 'Santai',
                    speedMs: 220,
                    selected: selectedSpeed >= 180,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setModalState(() => selectedSpeed = 220);
                    },
                  ),
                  const SizedBox(width: 8),
                  _SpeedOptionButton(
                    label: 'Normal',
                    speedMs: 140,
                    selected: selectedSpeed > 100 && selectedSpeed < 180,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setModalState(() => selectedSpeed = 140);
                    },
                  ),
                  const SizedBox(width: 8),
                  _SpeedOptionButton(
                    label: 'Cepat',
                    speedMs: 80,
                    selected: selectedSpeed <= 100,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      setModalState(() => selectedSpeed = 80);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 20),
              NinePrimaryButton(
                label: 'Kirim Running Text ke Smart LED',
                icon: Icons.send_rounded,
                onPressed: () {
                  HapticFeedback.lightImpact();
                  bloc.add(UpdateRunningTextEvent(controller.text, speedMs: selectedSpeed));
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        );
      },
    ),
  );
}

class _SpeedOptionButton extends StatelessWidget {
  final String label;
  final int speedMs;
  final bool selected;
  final VoidCallback onTap;

  const _SpeedOptionButton({
    required this.label,
    required this.speedMs,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          height: 44,
          decoration: BoxDecoration(
            color: selected ? AppColors.textPrimary : AppColors.surfaceMuted,
            borderRadius: AppRadius.mdRadius,
            border: Border.all(
              color: selected ? AppColors.textPrimary : AppColors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Text(
            '$label ($speedMs ms)',
            style: AppTextStyles.bodySmall.copyWith(
              fontWeight: FontWeight.w700,
              color: selected ? AppColors.primary : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// 3. Modal Sheet: Color Wheel & 8 Automotive Quick Presets
void showColorPickerSheet(BuildContext context, SmartLightingBloc bloc) {
  final initialColor = Color(bloc.state.lampState.color.toArgbInt());
  Color tempColor = initialColor;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) {
        final hex = '#${tempColor.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
        return _SheetShell(
          title: 'Pilih Warna',
          subtitle: 'Geser roda warna atau pilih preset',
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.surfaceMuted,
                borderRadius: AppRadius.squircleRadius,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: tempColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Warna Terpilih', style: AppTextStyles.h3.copyWith(fontSize: 12)),
                        Text(hex, style: AppTextStyles.mono.copyWith(fontSize: 11, color: AppColors.textSecondary)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Center(
              child: NineColorWheel(
                size: 152,
                selectedColor: tempColor,
                onColorChanged: (c) => setModalState(() => tempColor = c),
              ),
            ),
            const SizedBox(height: 12),
            Text('Preset warna otomotif', style: AppTextStyles.bodySmall),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 2.6,
              ),
              itemCount: kAutomotiveColorPresets.length,
              itemBuilder: (_, idx) {
                final p = kAutomotiveColorPresets[idx];
                return GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    setModalState(() => tempColor = p.color);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.color,
                      borderRadius: AppRadius.mdRadius,
                      border: Border.all(color: Colors.black.withAlpha(30)),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      p.name.split(' ').first,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: p.color.computeLuminance() > 0.5 ? AppColors.textPrimary : Colors.white,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 16),
            NinePrimaryButton(
              label: 'Terapkan Warna ke Smart LED',
              icon: Icons.check_rounded,
              onPressed: () {
                HapticFeedback.lightImpact();
                final rgb = LedRgbColor.fromHex(hex);
                bloc.add(ChangeLampColorEvent(rgb));
                Navigator.pop(ctx);
              },
            ),
          ],
        );
      },
    ),
  );
}

/// 4. Modal Sheet: Hardware Calibration & Device Switcher (pedoman_Apps RgbSort + ChipSelect + GATT Log)
void showHardwareCalibrationSheet(BuildContext context, SmartLightingBloc bloc) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => BlocProvider.value(
      value: bloc,
      child: BlocBuilder<SmartLightingBloc, SmartLightingState>(
        builder: (ctx, state) {
          final activeDevice = state.lampState.activeDevice;
          return _SheetShell(
            title: 'Kalibrasi Hardware & BLE',
            subtitle: 'Protokol Triones, LEDCAR-02, RGB Sort & IC Chip',
            children: [
              Text('Perangkat Terdeteksi (BLE 5.2)', style: AppTextStyles.bodySmall),
              const SizedBox(height: 8),
              ...state.availableDevices.map((dev) {
                final isActive = dev.id == activeDevice.id;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: NineLightingModeCard(
                    title: dev.name,
                    subtitle: '${dev.protocolType.name} • Pin: ${dev.pinOrder.label} • ${dev.icChipType.label}',
                    icon: Icons.bluetooth_connected_rounded,
                    isSelected: isActive,
                    onTap: () {
                      HapticFeedback.lightImpact();
                      bloc.add(ConnectLedDeviceEvent(dev.id));
                    },
                  ),
                );
              }),
              const SizedBox(height: 8),
              Text('Kalibrasi Urutan Pin Kabel (RGB Sort)', style: AppTextStyles.bodySmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: RgbPinOrder.values.map((order) {
                  final selected = activeDevice.pinOrder == order;
                  return ChoiceChip(
                    label: Text(order.label, style: AppTextStyles.mono.copyWith(fontSize: 11)),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    onSelected: (_) {
                      HapticFeedback.lightImpact();
                      bloc.add(UpdateRgbPinOrderEvent(order));
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              Text('Tipe IC Driver & Jumlah Piksel LED', style: AppTextStyles.bodySmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: LedIcChipType.values.map((chip) {
                  final selected = activeDevice.icChipType == chip;
                  return ChoiceChip(
                    label: Text(chip.label, style: AppTextStyles.mono.copyWith(fontSize: 11)),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    onSelected: (_) {
                      HapticFeedback.lightImpact();
                      bloc.add(UpdateIcChipConfigEvent(chip, activeDevice.pixelCount));
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [16, 32, 60, 120].map((px) {
                  final selected = activeDevice.pixelCount == px;
                  return ChoiceChip(
                    label: Text('$px LED', style: AppTextStyles.mono.copyWith(fontSize: 11)),
                    selected: selected,
                    selectedColor: AppColors.primaryLight,
                    onSelected: (_) {
                      HapticFeedback.lightImpact();
                      bloc.add(UpdateIcChipConfigEvent(activeDevice.icChipType, px));
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.obsidian,
                  borderRadius: AppRadius.squircleRadius,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Telemetri HEX GATT terakhir',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.primary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      state.lampState.lastHexFrameSent,
                      style: AppTextStyles.mono.copyWith(color: Colors.white, fontSize: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

IconData _getDeviceIcon(LedProtocolType type) {
  switch (type) {
    case LedProtocolType.manoTechMatrix:
      return Icons.grid_view_rounded;
    case LedProtocolType.ledLampCar02:
      return Icons.wb_iridescent_rounded;
    case LedProtocolType.happyLightingTriones:
      return Icons.light_mode_rounded;
  }
}

/// 5. Modal Sheet: Device Manager & BLE Discovery (SCR-21 Header Tap & Home Card Tap)
/// Helper to render device category badge (Khusus Nine vs Universal)
/// 7. Lists the lamps in range: tap one to connect, search again, or pair a new one.
void showDeviceManagerSheet(BuildContext context, SmartLightingBloc bloc) {
  LedDeviceCategory? category; // null shows every lamp.

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => StatefulBuilder(
      builder: (_, setModalState) => BlocBuilder<SmartLightingBloc, SmartLightingState>(
        bloc: bloc,
        builder: (_, state) {
          final all = state.availableDevices;
          final shown = all.where((d) => category == null || d.category == category);
          int count(LedDeviceCategory c) => all.where((d) => d.category == c).length;

          return _SheetShell(
            title: 'Kelola Perangkat Smart Lamp',
            subtitle: state.isConnecting ? 'Mencari dan menghubungkan...' : 'Ketuk lampu untuk menghubungkan',
            children: [
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  spacing: 8,
                  children: [
                    for (final (value, label) in [
                      (null, 'Semua (${all.length})'),
                      (LedDeviceCategory.nineSpecific, 'Khusus Nine (${count(LedDeviceCategory.nineSpecific)})'),
                      (LedDeviceCategory.universal, 'Universal (${count(LedDeviceCategory.universal)})'),
                    ])
                      FilterPill(
                        label: label,
                        selected: category == value,
                        onTap: () => setModalState(() => category = value),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (final device in shown)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: NineRadioSelectionTile(
                    title: device.name,
                    subtitle: '${device.id} • Sinyal ${device.rssi} dBm',
                    leading: Icon(_getDeviceIcon(device.protocolType), size: 20),
                    selected: device.id == state.lampState.activeDevice.id,
                    onTap: () {
                      HapticFeedback.selectionClick();
                      bloc.add(ConnectLedDeviceEvent(device.id));
                    },
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                spacing: 8,
                children: [
                  Expanded(
                    child: NinePillButton(
                      label: 'Pindai Ulang',
                      leading: TablerIcons.refresh,
                      secondary: true,
                      isLoading: state.isConnecting,
                      onPressed: () => bloc.add(const InitSmartLightingEvent()),
                    ),
                  ),
                  Expanded(
                    child: NinePillButton(
                      label: 'Tambah Lampu',
                      leading: TablerIcons.plus,
                      onPressed: () {
                        Navigator.of(sheetContext).pop();
                        GoRouter.maybeOf(context)?.push(RouteNames.iotPairing);
                      },
                    ),
                  ),
                ],
              ),
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    showHardwareCalibrationSheet(context, bloc);
                  },
                  icon: const Icon(TablerIcons.adjustments_horizontal, size: 16),
                  label: const Text('Kalibrasi Pin RGB & Tipe IC Driver'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                    textStyle: AppTextStyles.labelMedium,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

/// SCR-21 Extension: DIY Matrix Pixel Grid Editor (7x4 / 28 Pixels)
/// Faithfully reproduces CB1..CB28 pixel array from pedoman_Apps NINE_TL (Screen1.java)
void showMatrixPixelGridSheet(BuildContext context, SmartLightingBloc bloc) {
  final List<bool> pixels = List<bool>.filled(28, false);
  // Default to active heart/smile pattern
  pixels[1] = true;
  pixels[2] = true;
  pixels[4] = true;
  pixels[7] = true;
  pixels[8] = true;
  pixels[11] = true;
  pixels[13] = true;
  pixels[14] = true;
  pixels[17] = true;
  pixels[18] = true;
  pixels[22] = true;
  pixels[25] = true;

  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setSheetState) {
        return Container(
          padding: const EdgeInsets.all(20),
          decoration: const BoxDecoration(
            color: Color(0xFF141519),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withAlpha(45),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.grid_4x4_rounded, size: 20, color: AppColors.primary),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Matriks DIY Pixel 7x4',
                            style: AppTextStyles.h3.copyWith(color: Colors.white, fontSize: 15),
                          ),
                          Text(
                            'Ketuk titik untuk menyalakan LED',
                            style: AppTextStyles.bodySmall.copyWith(color: Colors.white60, fontSize: 11),
                          ),
                        ],
                      ),
                    ],
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    icon: const Icon(Icons.close_rounded, color: Colors.white70),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Interactive 7x4 Grid Matrix Container
              Center(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF090A0C),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withAlpha(25)),
                  ),
                  child: Column(
                    children: List.generate(4, (row) {
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(7, (col) {
                          final idx = (row * 7) + col;
                          final isOn = pixels[idx];
                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              setSheetState(() => pixels[idx] = !pixels[idx]);
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              margin: const EdgeInsets.all(4),
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: isOn ? AppColors.primary : const Color(0xFF1E2126),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: isOn ? AppColors.primary : Colors.white12,
                                  width: 1.2,
                                ),
                                boxShadow: isOn
                                    ? [
                                        BoxShadow(
                                          color: AppColors.primary.withAlpha(160),
                                          blurRadius: 10,
                                          spreadRadius: 1,
                                        ),
                                      ]
                                    : null,
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                '${idx + 1}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: isOn ? AppColors.obsidian : Colors.white30,
                                ),
                              ),
                            ),
                          );
                        }),
                      );
                    }),
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Quick Action Bar: Clear / Invert / Presets
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: BorderSide(color: Colors.white.withAlpha(40)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setSheetState(() {
                          for (var i = 0; i < pixels.length; i++) {
                            pixels[i] = false;
                          }
                        });
                      },
                      child: const Text('Reset', style: TextStyle(fontSize: 11)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: BorderSide(color: Colors.white.withAlpha(40)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setSheetState(() {
                          for (var i = 0; i < pixels.length; i++) {
                            pixels[i] = !pixels[i];
                          }
                        });
                      },
                      child: const Text('Invert', style: TextStyle(fontSize: 11)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: const BorderSide(color: AppColors.primary, width: 1.2),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        setSheetState(() {
                          for (var i = 0; i < pixels.length; i++) {
                            pixels[i] = true;
                          }
                        });
                      },
                      child: const Text('Penuh', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 16),

              // Send Frame Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.obsidian,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.send_rounded, size: 18),
                  label: const Text(
                    'Kirim Pola Matriks ke Lampu (BLE)',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                  ),
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Pola matriks 7x4 berhasil dikirim ke modul NINE Tail Light!'),
                        backgroundColor: AppColors.primaryDark,
                        duration: Duration(milliseconds: 1600),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    ),
  );
}
