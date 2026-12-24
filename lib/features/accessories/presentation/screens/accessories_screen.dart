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
import '../../../../shared/widgets/bento/nine_dashed_card.dart';
import '../../../smart_lighting/presentation/blocs/smart_lighting_bloc.dart';
import '../../../smart_lighting/presentation/blocs/smart_lighting_state.dart';
import '../../../smart_lighting/presentation/widgets/smart_lamp_modals.dart';
import '../../domain/entities/accessory_hub_entity.dart';
import '../blocs/accessories_bloc.dart';
import '../blocs/accessories_event.dart';
import '../blocs/accessories_state.dart';
import '../utils/accessory_formatters.dart';
import '../widgets/add_component_sheet.dart';

/// SCR-15: Aksesoris Terpasang (IoT Hub).
class AccessoriesScreen extends StatelessWidget {
  const AccessoriesScreen({super.key});

  @override
  Widget build(BuildContext context) => const _AccessoriesHubView();
}

class _AccessoriesHubView extends StatelessWidget {
  const _AccessoriesHubView();

  void _openPairingFlow(BuildContext context) {
    unawaited(HapticFeedback.lightImpact());
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(
        router
            .push<PairedAccessoryItemEntity>(RouteNames.iotPairing)
            .then((paired) {
          if (paired != null && context.mounted) {
            context
                .read<AccessoriesBloc>()
                .add(RegisterPairedAccessoryEvent(paired));
          }
        }),
      );
      return;
    }
    showDeviceManagerSheet(context, context.read<SmartLightingBloc>());
  }

  void _openRoute(BuildContext context, String route) {
    unawaited(HapticFeedback.lightImpact());
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.push(route));
    }
  }

  void _navigateToMall(BuildContext context) {
    unawaited(HapticFeedback.lightImpact());
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.go(RouteNames.mall);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Membuka katalog Nine Mall...'),
          duration: Duration(seconds: 1),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: BlocBuilder<AccessoriesBloc, AccessoriesState>(
        builder: (context, state) {
          final summary = state.summary;

          return SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: AppSpacing.dockBottomBuffer),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HubHeader(
                  onBuy: () => _navigateToMall(context),
                  onAdd: () => _openPairingFlow(context),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppSpacing.screenGutter),
                  child: _buildBodyContent(context, state, summary),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildBodyContent(
    BuildContext context,
    AccessoriesState state,
    AccessoryHubSummaryEntity? summary,
  ) {
    if (state.status == AccessoriesStatus.loading && summary == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: AppSpacing.space8),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (state.status == AccessoriesStatus.failure && summary == null) {
      return NineErrorState(
        title: 'Gagal Memuat Aksesoris',
        message: state.errorMessage ??
            'Terjadi kendala saat memuat data aksesoris.',
        onRetry: () =>
            context.read<AccessoriesBloc>().add(const LoadAccessoriesHubEvent()),
      );
    }

    if (summary == null) {
      return const SizedBox.shrink();
    }

    final selected = state.selectedCategory;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFilterBar(context, summary, selected),
        const SizedBox(height: AppSpacing.space4),
        if ((selected == AccessoryCategory.all ||
                selected == AccessoryCategory.gps) &&
            summary.gpsDevice != null) ...[
          _buildGpsCard(context, summary.gpsDevice!),
          const SizedBox(height: AppSpacing.listGap),
        ],
        if ((selected == AccessoryCategory.all ||
                selected == AccessoryCategory.dashcam) &&
            summary.dashcamDevice != null) ...[
          _buildDashcamCard(context, summary.dashcamDevice!),
          const SizedBox(height: AppSpacing.listGap),
        ],
        if ((selected == AccessoryCategory.all ||
                selected == AccessoryCategory.led) &&
            summary.ledCount > 0) ...[
          _buildLedCard(context),
          const SizedBox(height: AppSpacing.listGap),
        ],
        for (final extra in summary.extraPairedDevices)
          if (_matchesCategory(selected, extra.kind)) ...[
            _buildPairedExtraCard(context, extra),
            const SizedBox(height: AppSpacing.listGap),
          ],
        if (selected == AccessoryCategory.all ||
            selected == AccessoryCategory.components) ...[
          _buildComponentsCard(context, summary),
          const SizedBox(height: AppSpacing.listGap),
        ],
        NineDashedCard(
          onTap: () => _openPairingFlow(context),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppRadius.squircleRadius,
                ),
                child: const Icon(TablerIcons.plus, size: 24, color: AppColors.ink),
              ),
              const SizedBox(width: AppSpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tautkan Aksesoris Baru', style: AppTextStyles.labelMedium),
                    const SizedBox(height: 2),
                    Text(
                      'Tambahkan Dashcam, Smart LED, atau GPS Tracker Nine',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  bool _matchesCategory(
    AccessoryCategory selected,
    PairingDeviceKind kind,
  ) {
    if (selected == AccessoryCategory.all) return true;
    switch (kind) {
      case PairingDeviceKind.gps:
        return selected == AccessoryCategory.gps;
      case PairingDeviceKind.dashcam:
        return selected == AccessoryCategory.dashcam;
      case PairingDeviceKind.smartLed:
        return selected == AccessoryCategory.led;
    }
  }

  Widget _buildPairedExtraCard(
    BuildContext context,
    PairedAccessoryItemEntity item,
  ) {
    final route = switch (item.kind) {
      PairingDeviceKind.gps => RouteNames.iotGps,
      PairingDeviceKind.dashcam => RouteNames.iotDashcam,
      PairingDeviceKind.smartLed => RouteNames.smartLampStudio,
    };
    final icon = switch (item.kind) {
      PairingDeviceKind.gps => TablerIcons.map_pin,
      PairingDeviceKind.dashcam => TablerIcons.video,
      PairingDeviceKind.smartLed => TablerIcons.bulb,
    };

    return NineCard(
      radius: NineCardRadius.card,
      interactive: true,
      onTap: () => _openRoute(context, route),
      child: Row(
        children: [
          NineIconBox(icon: Icon(icon)),
          const SizedBox(width: AppSpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name, style: AppTextStyles.labelLarge),
                Text(
                  '${item.imeiOrSerial} • ${item.vehicleName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.space2),
          const FittedBox(
            fit: BoxFit.scaleDown,
            child: NineStatusPill(label: 'Tertaut'),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterBar(
    BuildContext context,
    AccessoryHubSummaryEntity summary,
    AccessoryCategory selected,
  ) {
    return NineCard(
      radius: NineCardRadius.card,
      padding: NineCardPadding.sm,
      child: Row(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildCategoryChip(
                    context,
                    AccessoryCategory.all,
                    'Semua (${summary.totalDevicesCount})',
                    selected == AccessoryCategory.all,
                  ),
                  const SizedBox(width: AppSpacing.space2),
                  _buildCategoryChip(
                    context,
                    AccessoryCategory.gps,
                    'GPS 4G (${summary.gpsCount})',
                    selected == AccessoryCategory.gps,
                  ),
                  const SizedBox(width: AppSpacing.space2),
                  _buildCategoryChip(
                    context,
                    AccessoryCategory.dashcam,
                    'Kamera 4K (${summary.dashcamCount})',
                    selected == AccessoryCategory.dashcam,
                  ),
                  const SizedBox(width: AppSpacing.space2),
                  _buildCategoryChip(
                    context,
                    AccessoryCategory.led,
                    'Smart LED (${summary.totalLedCount})',
                    selected == AccessoryCategory.led,
                  ),
                  const SizedBox(width: AppSpacing.space2),
                  _buildCategoryChip(
                    context,
                    AccessoryCategory.components,
                    'Suku Cadang (${summary.maintenanceParts.length})',
                    selected == AccessoryCategory.components,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.space2),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.space2,
              vertical: AppSpacing.space1,
            ),
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: AppRadius.pillRadius,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  TablerIcons.car,
                  size: 14,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: AppSpacing.space1),
                Text(
                  summary.vehicleName,
                  style: AppTextStyles.tabularXs.copyWith(
                    color: AppColors.obsidian,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryChip(
    BuildContext context,
    AccessoryCategory category,
    String label,
    bool isSelected,
  ) {
    return GestureDetector(
      onTap: () {
        unawaited(HapticFeedback.lightImpact());
        context
            .read<AccessoriesBloc>()
            .add(SelectAccessoryCategoryEvent(category));
      },
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.space3),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.ink : AppColors.surfaceSubtle,
          borderRadius: AppRadius.pillRadius,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            fontWeight: FontWeight.w700,
            color: isSelected ? AppColors.textInverse : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildLedCard(BuildContext context) {
    return BlocBuilder<SmartLightingBloc, SmartLightingState>(
      builder: (context, lighting) {
        final device = lighting.lampState.activeDevice;
        return NineCard(
          interactive: true,
          onTap: () => _openRoute(context, RouteNames.smartLampStudio),
          footer: Row(
            children: [
              const Icon(TablerIcons.palette, size: 14, color: AppColors.ink),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Presets & Kontrol RGB',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              Text('Atur Warna', style: AppTextStyles.tabularSmall),
              const Icon(TablerIcons.chevron_right, size: 16, color: AppColors.ink),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppRadius.mdRadius,
                ),
                child: const Icon(TablerIcons.bulb, size: 22, color: AppColors.textPrimary),
              ),
              const SizedBox(width: AppSpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Smart Custom LED Matrix',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelLarge,
                    ),
                    const SizedBox(height: AppSpacing.space1),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.space2,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: AppRadius.smRadius,
                      ),
                      child: Text(
                        'ID: ${device.id}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              const FittedBox(
                fit: BoxFit.scaleDown,
                child: NineStatusPill(label: 'Online'),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildGpsCard(BuildContext context, GpsDeviceSummaryEntity gps) {
    return NineCard(
      radius: NineCardRadius.card,
      interactive: true,
      onTap: () => _openRoute(context, RouteNames.iotGps),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                const Icon(
                  TablerIcons.clock,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.space1),
                Flexible(
                  child: Text(
                    AccessoryFormatters.lastUpdated(
                      gps.lastUpdatedAt,
                      DateTime.now(),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.space2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Buka Peta',
                style: AppTextStyles.tabularSmall.copyWith(
                  color: AppColors.obsidian,
                ),
              ),
              const Icon(
                TablerIcons.chevron_right,
                size: 16,
                color: AppColors.obsidian,
              ),
            ],
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppRadius.mdRadius,
                ),
                child: const Icon(
                  TablerIcons.map_pin,
                  size: 22,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.space2,
                      runSpacing: AppSpacing.space1,
                      children: [
                        Text(gps.name, style: AppTextStyles.labelLarge),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.space2,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: AppRadius.smRadius,
                          ),
                          child: Text(
                            'UUID: ${gps.serial}',
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Baterai ${gps.batteryPercent}% • Sisa Kuota ${AccessoryFormatters.quota(gps.quotaRemainingMb)}',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: NineStatusPill(
                  label: gps.isOnline ? 'Online' : 'Offline',
                  tone: gps.isOnline ? NineTone.green : NineTone.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space3),
          Text(gps.lastAddress, style: AppTextStyles.labelMedium),
        ],
      ),
    );
  }

  Widget _buildDashcamCard(
    BuildContext context,
    DashcamDeviceSummaryEntity dashcam,
  ) {
    return NineCard(
      radius: NineCardRadius.card,
      interactive: true,
      onTap: () => _openRoute(context, RouteNames.iotDashcam),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              children: [
                const Icon(
                  TablerIcons.device_sd_card,
                  size: 14,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: AppSpacing.space1),
                Flexible(
                  child: Text(
                    'Penyimpanan ${dashcam.storageUsedGb.toStringAsFixed(1)} / ${dashcam.storageTotalGb.toStringAsFixed(0)} GB',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.space2),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Streaming & Galeri',
                style: AppTextStyles.tabularSmall.copyWith(
                  color: AppColors.obsidian,
                ),
              ),
              const Icon(
                TablerIcons.chevron_right,
                size: 16,
                color: AppColors.obsidian,
              ),
            ],
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.surfaceSubtle,
              borderRadius: AppRadius.mdRadius,
            ),
            child: const Icon(
              TablerIcons.video,
              size: 22,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(width: AppSpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.space2,
                  runSpacing: AppSpacing.space1,
                  children: [
                    Text(dashcam.name, style: AppTextStyles.labelLarge),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.space2,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: AppRadius.smRadius,
                      ),
                      child: Text(
                        'UUID: ${dashcam.serial}',
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Baterai ${dashcam.batteryPercent}% • Sisa Kuota ${AccessoryFormatters.quota(dashcam.quotaRemainingMb)}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.space2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: NineStatusPill(
              label: dashcam.isOnline ? 'Online' : 'Offline',
              tone: dashcam.isOnline ? NineTone.green : NineTone.danger,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildComponentsCard(
    BuildContext context,
    AccessoryHubSummaryEntity summary,
  ) {
    return NineCard(
      radius: NineCardRadius.card,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppRadius.mdRadius,
                ),
                child: const Icon(
                  TablerIcons.gauge,
                  size: 22,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(width: AppSpacing.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Suku Cadang & Jarak Tempuh GPS',
                      style: AppTextStyles.labelLarge,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Total Odometer: ${AccessoryFormatters.kilometers(summary.odometerKm)}',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              const FittedBox(
                fit: BoxFit.scaleDown,
                child: NineStatusPill(label: 'Online'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space3),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < summary.maintenanceParts.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.space2),
                  _buildPartItem(summary.maintenanceParts[i]),
                ],
                const SizedBox(width: AppSpacing.space2),
                SizedBox(
                  width: 105,
                  height: 72,
                  child: NineDashedCard(
                    radius: AppRadius.md,
                    padding: EdgeInsets.zero,
                    onTap: () => unawaited(showAddComponentSheet(context)),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(TablerIcons.plus, size: 14, color: AppColors.textSecondary),
                        const SizedBox(height: 2),
                        Text(
                          'Tambah Baru',
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.space2),
          const Divider(height: 1, color: AppColors.borderSubtle),
          InkWell(
            onTap: () => unawaited(showAddComponentSheet(context)),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  const Icon(TablerIcons.plus, size: 14, color: AppColors.ink),
                  const SizedBox(width: AppSpacing.space1),
                  Flexible(
                    child: Text(
                      'Tambah Komponen Suku Cadang Baru',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.labelMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartItem(MaintenancePartEntity part) {
    return Container(
      width: 164,
      padding: const EdgeInsets.all(AppSpacing.space2),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: AppRadius.mdRadius,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  part.name,
                  style: AppTextStyles.labelMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.space1),
              Text(
                AccessoryFormatters.percent(part.wearRatio),
                style: AppTextStyles.tabularXs,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space1),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: part.wearRatio,
              backgroundColor: AppColors.border,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
              minHeight: 5,
            ),
          ),
          const SizedBox(height: AppSpacing.space1),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  'Sisa ${AccessoryFormatters.kilometers(part.remainingKm)}',
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.space1),
              Text(
                part.needsService ? 'Servis' : 'Baik',
                style: AppTextStyles.caption.copyWith(
                  fontWeight: FontWeight.w700,
                  color: part.needsService
                      ? AppColors.warningText
                      : AppColors.successText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Carbon header with the inline "Beli di Nine Mall" link and a 44px add button.
class _HubHeader extends StatelessWidget {
  final VoidCallback onBuy;
  final VoidCallback onAdd;

  const _HubHeader({required this.onBuy, required this.onAdd});

  @override
  Widget build(BuildContext context) {
    final copy = AppTextStyles.bodySmall.copyWith(
      color: AppColors.textInverse.withValues(alpha: 0.75),
    );
    return NinePatternHeader(
      title: 'Aksesoris Terpasang',
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      actions: [
        Tooltip(
          message: 'Tambah Aksesoris Baru',
          child: Material(
            color: AppColors.textInverse.withValues(alpha: 0.1),
            shape: RoundedRectangleBorder(
              borderRadius: AppRadius.squircleRadius,
              side: BorderSide(color: AppColors.textInverse.withValues(alpha: 0.15)),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onAdd,
              child: const SizedBox.square(
                dimension: 44,
                child: Icon(TablerIcons.plus, size: 20, color: AppColors.textInverse),
              ),
            ),
          ),
        ),
      ],
      bottom: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.space1,
        children: [
          Text('Kendalikan perangkat real-time. Belum punya?', style: copy),
          InkWell(
            onTap: onBuy,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Beli di Nine Mall',
                  style: copy.copyWith(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Icon(TablerIcons.chevron_right, size: 13, color: AppColors.primary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
