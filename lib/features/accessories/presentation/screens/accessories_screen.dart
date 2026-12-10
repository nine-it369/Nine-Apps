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
import '../../../smart_lighting/presentation/blocs/smart_lighting_bloc.dart';
import '../../../smart_lighting/presentation/widgets/home_hero_led_card.dart';
import '../../../smart_lighting/presentation/widgets/smart_lamp_modals.dart';
import '../../domain/entities/accessory_hub_entity.dart';
import '../blocs/accessories_bloc.dart';
import '../blocs/accessories_event.dart';
import '../blocs/accessories_state.dart';
import '../utils/accessory_formatters.dart';

/// SCR-15: Aksesoris Terpasang (IoT Hub)
/// Built with Clean Architecture (`AccessoriesBloc`) and `package:nine_ui_app` components.
class AccessoriesScreen extends StatelessWidget {
  const AccessoriesScreen({super.key});

  @override
  Widget build(BuildContext context) => const _AccessoriesHubView();
}

class _AccessoriesHubView extends StatelessWidget {
  const _AccessoriesHubView();

  void _openDeviceManager(BuildContext context) {
    unawaited(HapticFeedback.lightImpact());
    showDeviceManagerSheet(context, context.read<SmartLightingBloc>());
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
                NinePatternHeader(
                  title: 'Aksesoris Terpasang',
                  subtitle: 'Kendalikan perangkat real-time kendaraan Anda.',
                  pattern: NinePatternKind.carbonFiber,
                  actions: [
                    IconButton(
                      onPressed: () => _openDeviceManager(context),
                      tooltip: 'Tambah Aksesoris Baru',
                      icon: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.obsidianSurface,
                          borderRadius: AppRadius.mdRadius,
                          border: Border.all(
                            color: AppColors.textInverse.withValues(alpha: 0.16),
                          ),
                        ),
                        child: const Icon(
                          TablerIcons.plus,
                          size: 20,
                          color: AppColors.textInverse,
                        ),
                      ),
                    ),
                  ],
                  bottom: GestureDetector(
                    onTap: () => _navigateToMall(context),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Beli di Nine Mall',
                          style: AppTextStyles.labelMedium.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.space1),
                        const Icon(
                          TablerIcons.chevron_right,
                          size: 16,
                          color: AppColors.primary,
                        ),
                      ],
                    ),
                  ),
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
        message: state.errorMessage ?? 'Terjadi kendala saat memuat data aksesoris.',
        retryLabel: 'Coba Lagi',
        onRetry: () => context.read<AccessoriesBloc>().add(const LoadAccessoriesHubEvent()),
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
        if (selected == AccessoryCategory.all || selected == AccessoryCategory.led) ...[
          _buildSmartLightingSection(),
          const SizedBox(height: AppSpacing.space4),
        ],
        if ((selected == AccessoryCategory.all || selected == AccessoryCategory.gps) &&
            summary.gpsDevice != null) ...[
          _buildGpsCard(summary.gpsDevice!),
          const SizedBox(height: AppSpacing.listGap),
        ],
        if ((selected == AccessoryCategory.all || selected == AccessoryCategory.dashcam) &&
            summary.dashcamDevice != null) ...[
          _buildDashcamCard(summary.dashcamDevice!),
          const SizedBox(height: AppSpacing.listGap),
        ],
        if (selected == AccessoryCategory.all || selected == AccessoryCategory.components) ...[
          _buildComponentsCard(summary),
          const SizedBox(height: AppSpacing.listGap),
        ],
        NineDashedActionTile(
          icon: TablerIcons.plus,
          title: 'Tautkan Aksesoris Baru',
          subtitle:
              'Tambahkan Dashcam, Smart LED (Khusus Nine / Universal), atau GPS Tracker Nine',
          onTap: () => _openDeviceManager(context),
        ),
      ],
    );
  }

  Widget _buildFilterBar(
    BuildContext context,
    AccessoryHubSummaryEntity summary,
    AccessoryCategory selected,
  ) {
    return NineCard(
      radius: NineCardRadius.bento,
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
                    AccessoryCategory.led,
                    'Smart LED (${summary.ledCount})',
                    selected == AccessoryCategory.led,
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
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                  style: AppTextStyles.mono.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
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
        context.read<AccessoriesBloc>().add(SelectAccessoryCategoryEvent(category));
      },
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.obsidian : AppColors.surfaceSubtle,
          borderRadius: AppRadius.pillRadius,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTextStyles.labelSmall.copyWith(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: isSelected ? AppColors.textInverse : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildSmartLightingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: AppColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'SMART LIGHTING IOT',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.space2),
            Flexible(
              child: Text(
                'Khusus Nine & Universal',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: AppTextStyles.bodySmall.copyWith(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.space2),
        const HomeHeroLedCard(),
      ],
    );
  }

  Widget _buildGpsCard(GpsDeviceSummaryEntity gps) {
    return NineCard(
      radius: NineCardRadius.bento,
      padding: NineCardPadding.md,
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
                    AccessoryFormatters.lastUpdated(gps.lastUpdatedAt, DateTime.now()),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall.copyWith(
                      fontSize: 11,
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
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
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
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Text(gps.name, style: AppTextStyles.h3.copyWith(fontSize: 13.5)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceSubtle,
                            borderRadius: AppRadius.smRadius,
                          ),
                          child: Text(
                            'UUID: ${gps.serial}',
                            style: AppTextStyles.mono.copyWith(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Baterai ${gps.batteryPercent}% • Sisa Kuota ${AccessoryFormatters.quota(gps.quotaRemainingMb)}',
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 10.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              NineStatusPill(
                label: gps.isOnline ? 'Online' : 'Offline',
                tone: gps.isOnline ? NineTone.green : NineTone.danger,
                surface: NineStatusSurface.soft,
                borderless: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space3),
          Text(
            gps.lastAddress,
            style: AppTextStyles.h3.copyWith(fontSize: 12.5),
          ),
        ],
      ),
    );
  }

  Widget _buildDashcamCard(DashcamDeviceSummaryEntity dashcam) {
    return NineCard(
      radius: NineCardRadius.bento,
      padding: NineCardPadding.md,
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
                      fontSize: 11,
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
                style: AppTextStyles.labelSmall.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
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
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    Text(dashcam.name, style: AppTextStyles.h3.copyWith(fontSize: 13.5)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceSubtle,
                        borderRadius: AppRadius.smRadius,
                      ),
                      child: Text(
                        'UUID: ${dashcam.serial}',
                        style: AppTextStyles.mono.copyWith(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Baterai ${dashcam.batteryPercent}% • Sisa Kuota ${AccessoryFormatters.quota(dashcam.quotaRemainingMb)}',
                  style: AppTextStyles.bodySmall.copyWith(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.space2),
          NineStatusPill(
            label: dashcam.isOnline ? 'Online' : 'Offline',
            tone: dashcam.isOnline ? NineTone.green : NineTone.danger,
            surface: NineStatusSurface.soft,
            borderless: true,
          ),
        ],
      ),
    );
  }

  Widget _buildComponentsCard(AccessoryHubSummaryEntity summary) {
    return NineCard(
      radius: NineCardRadius.bento,
      padding: NineCardPadding.md,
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
                      style: AppTextStyles.h3.copyWith(fontSize: 13.5),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Total Odometer: ${AccessoryFormatters.kilometers(summary.odometerKm)}',
                      style: AppTextStyles.bodySmall.copyWith(
                        fontSize: 10.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              const NineStatusPill(
                label: 'Aktif',
                tone: NineTone.green,
                surface: NineStatusSurface.soft,
                borderless: true,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space3),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (int i = 0; i < summary.maintenanceParts.length; i++) ...[
                  if (i > 0) const SizedBox(width: AppSpacing.space2),
                  _buildPartItem(summary.maintenanceParts[i]),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartItem(MaintenancePartEntity part) {
    return Container(
      width: 164,
      padding: const EdgeInsets.all(10),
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
                  style: AppTextStyles.h3.copyWith(fontSize: 11.5),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: AppSpacing.space1),
              Text(
                AccessoryFormatters.percent(part.wearRatio),
                style: AppTextStyles.mono.copyWith(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: part.wearRatio,
              backgroundColor: AppColors.border,
              valueColor: AlwaysStoppedAnimation<Color>(
                part.needsService ? AppColors.warning : AppColors.primaryDark,
              ),
              minHeight: 5,
            ),
          ),
          const SizedBox(height: 6),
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
                  color: part.needsService ? AppColors.warningText : AppColors.successText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
