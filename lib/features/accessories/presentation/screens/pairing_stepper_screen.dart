import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../../shared/widgets/layout/section_title.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/controls/filter_pill.dart';
import '../../../../shared/widgets/layout/light_status_bar.dart';
import '../../domain/entities/accessory_hub_entity.dart';
import '../blocs/pairing_bloc.dart';
import '../../../../shared/widgets/layout/message_card.dart';

/// SCR-20: IoT Device Pairing Stepper (`/iot/pairing`).
class PairingStepperScreen extends StatefulWidget {
  const PairingStepperScreen({super.key});

  @override
  State<PairingStepperScreen> createState() => _PairingStepperScreenState();
}

class _PairingStepperScreenState extends State<PairingStepperScreen> {
  final TextEditingController _imeiController = TextEditingController();

  @override
  void dispose() {
    _imeiController.dispose();
    super.dispose();
  }

  String _kindLabel(PairingDeviceKind kind) {
    switch (kind) {
      case PairingDeviceKind.gps:
        return 'GPS 4G';
      case PairingDeviceKind.dashcam:
        return 'Dashcam 4K';
      case PairingDeviceKind.smartLed:
        return 'Smart LED';
    }
  }

  void _showDetectedDeviceModal(
    BuildContext context,
    PairedAccessoryItemEntity device,
  ) {
    unawaited(
      NineBottomSheet.show<void>(
        context: context,
        title: 'Perangkat Terdeteksi',
        child: Builder(
          builder: (sheetCtx) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              NineKeyValueTable(
                rows: [
                  NineKeyValueRowData(label: 'Nama Unit', value: device.name),
                  NineKeyValueRowData(
                    label: 'IMEI / Serial',
                    value: device.imeiOrSerial,
                  ),
                  NineKeyValueRowData(
                    label: 'Kendaraan Target',
                    value: device.vehicleName,
                  ),
                  const NineKeyValueRowData(
                    label: 'Status',
                    value: 'Siap Ditautkan',
                    valueTone: NineTone.green,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.space4),
              NineButton(
                text: 'Simpan ke Aksesoris',
                block: true,
                leadingIcon: const Icon(TablerIcons.check, size: 16),
                onPressed: () {
                  Navigator.of(sheetCtx).pop();
                  Navigator.of(context).pop<PairedAccessoryItemEntity>(device);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PairingBloc, PairingState>(
      listenWhen: (prev, curr) =>
          prev.detectedDevice != curr.detectedDevice ||
          (curr.status == PairingLoadStatus.loaded &&
              prev.errorMessage != curr.errorMessage),
      listener: (context, state) {
        if (state.detectedDevice != null) {
          _showDetectedDeviceModal(context, state.detectedDevice!);
          context.read<PairingBloc>().add(const ResetDetectedDeviceEvent());
        } else if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(state.errorMessage!)),
          );
        }
      },
      builder: (context, state) {
        if (state.status == PairingLoadStatus.loading) {
          return const Scaffold(
            backgroundColor: AppColors.canvas,
            body: NineScreenLoading(
              message: 'Menyiapkan pemindai perangkat IoT...',
            ),
          );
        }

        if (state.status == PairingLoadStatus.error) {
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
                    NineMessageCard.error(
                      title: 'Tautkan Perangkat Belum Tersedia',
                      message: state.errorMessage ??
                          'Layanan penautan perangkat IoT sedang dalam persiapan backend.',
                      onRetry: () => context
                          .read<PairingBloc>()
                          .add(const LoadPairingOptionsEvent()),
                    ),
                    const Spacer(),
                  ],
                ),
              ),
            ),
          );
        }

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SingleChildScrollView(
            child: Column(
              children: [
                _buildScannerStage(context, state),
                NineCurvedSheetContainer(
                  child: _buildFormSheet(context, state),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildScannerStage(BuildContext context, PairingState state) {
    return LightStatusBar(
      child: SizedBox(
        height: 356 + MediaQuery.paddingOf(context).top,
        width: double.infinity,
        child: NineQrScannerFrame(
        animateLaser: false,
        reticleSize: 148, // Fits between the title and the instructions.
        cameraPreview: ColoredBox(
          color: NineColors.stageDark,
          child: Center(
            child: Icon(
              state.isTorchOn ? TablerIcons.bulb_filled : TablerIcons.qrcode,
              size: 64,
              color: AppColors.primary.withValues(alpha: 0.45),
            ),
          ),
        ),
        topBar: Row(
          children: [
            NineBackButton.glass(
              onPressed: () => unawaited(Navigator.of(context).maybePop()),
            ),
            const SizedBox(width: AppSpacing.space3),
            Expanded(
              child: Text(
                'Tautkan Perangkat IoT',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.titleMedium.copyWith(
                  color: AppColors.textInverse,
                ),
              ),
            ),
          ],
        ),
        instructionText:
            'Arahkan kamera ke stiker QR perangkat',
        bottomActions: [
          NineButton.smokedGlass(
            text: state.isTorchOn ? 'Senter ON' : 'Senter',
            size: NineSize.sm,
            leadingIcon: Icon(
              state.isTorchOn ? TablerIcons.bolt : TablerIcons.bolt_off,
              size: 16,
            ),
            onPressed: () => context
                .read<PairingBloc>()
                .add(const TogglePairingTorchEvent()),
          ),
          NineButton.smokedGlass(
            text: 'Galeri QR',
            size: NineSize.sm,
            leadingIcon: const Icon(TablerIcons.photo, size: 16),
            onPressed: () {
              _imeiController.text = '9N-QR-202699';
              context.read<PairingBloc>().add(
                    const LookupPairingImeiEvent('9N-QR-202699'),
                  );
            },
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildFormSheet(BuildContext context, PairingState state) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('1. Pilih jenis perangkat'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: PairingDeviceKind.values.map((kind) {
              final selected = state.selectedKind == kind;
              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.space2),
                child: FilterPill(
                  label: _kindLabel(kind),
                  selected: selected,
                  onTap: () => context
                      .read<PairingBloc>()
                      .add(SelectPairingKindEvent(kind)),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: AppSpacing.space4),
        const SectionTitle('2. Pilih kendaraan'),
        for (var i = 0; i < state.availableVehicles.length; i++) ...[
          if (i > 0) const SizedBox(height: AppSpacing.space2),
          NineRadioSelectionTile(
            title: state.availableVehicles[i],
            leading: const Icon(TablerIcons.car),
            selected: state.selectedVehicle == state.availableVehicles[i],
            onTap: () => context.read<PairingBloc>().add(
                  SelectPairingVehicleEvent(state.availableVehicles[i]),
                ),
          ),
        ],
        const SizedBox(height: AppSpacing.space4),
        const SectionTitle('3. Masukkan IMEI atau serial'),
        NineFieldGroup(
          label: 'Nomor IMEI / Serial Perangkat',
          child: NineFormField(
            controller: _imeiController,
            hint: 'Cth: 9F4A-99812 atau 4C-9902',
            onChanged: (_) {},
          ),
        ),
        const SizedBox(height: AppSpacing.space4),
        NineButton.obsidian(
          text: 'Deteksi & Tautkan Perangkat',
          block: true,
          leadingIcon: const Icon(TablerIcons.link, size: 16),
          onPressed: state.isLookingUp
              ? null
              : () => context.read<PairingBloc>().add(
                    LookupPairingImeiEvent(_imeiController.text),
                  ),
        ),
      ],
    );
  }
}
