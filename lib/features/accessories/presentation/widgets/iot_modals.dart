import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../gps/domain/entities/gps_entities.dart';

/// Unified SIM Data Quota Modal for GPS & Dashcam devices.
Future<void> showIotSimQuotaModal({
  required BuildContext context,
  required String deviceName,
  required String serial,
  required double remainingMb,
  required double totalMb,
}) {
  final usedRatio =
      totalMb > 0 ? ((totalMb - remainingMb) / totalMb).clamp(0.0, 1.0) : 0.0;
  final remainingLabel = remainingMb >= 1024
      ? '${(remainingMb / 1024).toStringAsFixed(1)} GB'
      : '${remainingMb.toStringAsFixed(1)} MB';

  return NineBottomSheet.show<void>(
    context: context,
    title: 'Kuota SIM $deviceName',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        NineHealthProgressTile(
          label: 'Sisa Kuota Data 4G',
          progress: usedRatio,
          valueText: remainingLabel,
          caption: 'Serial $serial • Paket IoT M2M Aktif',
        ),
        const SizedBox(height: AppSpacing.space3),
        NineKeyValueTable(
          rows: [
            NineKeyValueRowData(label: 'Perangkat', value: deviceName),
            NineKeyValueRowData(label: 'UUID / SIM', value: serial),
            NineKeyValueRowData(
              label: 'Sisa Kuota',
              value: remainingLabel,
              valueTone: usedRatio >= 0.8 ? NineTone.warning : NineTone.green,
            ),
            const NineKeyValueRowData(
              label: 'Masa Aktif',
              value: 'Aktif 30 Hari',
            ),
          ],
        ),
      ],
    ),
  );
}

/// Unified Battery & Power Mode Modal for GPS & Dashcam devices.
Future<void> showIotBatteryModal({
  required BuildContext context,
  required String deviceName,
  required int batteryPercent,
  GpsBatteryMode? activeMode,
  ValueChanged<GpsBatteryMode>? onSelectMode,
}) {
  return NineBottomSheet.show<void>(
    context: context,
    title: 'Daya & Baterai $deviceName',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NineHealthProgressTile(
          label: 'Kapasitas Baterai Cadangan',
          progress: (batteryPercent / 100).clamp(0.0, 1.0),
          valueText: '$batteryPercent%',
          progressColor: batteryPercent <= 20
              ? AppColors.danger
              : AppColors.primaryDark,
          caption: 'Terhubung ke aki utama 12.6V dengan proteksi cut-off.',
        ),
        if (activeMode != null && onSelectMode != null) ...[
          const SizedBox(height: AppSpacing.space4),
          Text('MODE PELACAKAN DAYA', style: AppTextStyles.microHeader),
          const SizedBox(height: AppSpacing.space2),
          for (final mode in GpsBatteryMode.values) ...[
            NineRadioSelectionTile(
              title: _batteryModeTitle(mode),
              subtitle: _batteryModeDesc(mode),
              leading: const Icon(TablerIcons.bolt),
              selected: activeMode == mode,
              onTap: () {
                onSelectMode(mode);
                unawaited(Navigator.of(context).maybePop());
              },
            ),
            const SizedBox(height: AppSpacing.space2),
          ],
        ],
      ],
    ),
  );
}

String _batteryModeTitle(GpsBatteryMode mode) {
  switch (mode) {
    case GpsBatteryMode.performance:
      return 'Performa Real-Time (3 detik)';
    case GpsBatteryMode.balanced:
      return 'Seimbang (15 detik)';
    case GpsBatteryMode.powerSaver:
      return 'Hemat Daya Parkir (60 detik)';
  }
}

String _batteryModeDesc(GpsBatteryMode mode) {
  switch (mode) {
    case GpsBatteryMode.performance:
      return 'Update posisi sangat cepat untuk pemantauan aktif';
    case GpsBatteryMode.balanced:
      return 'Direkomendasikan untuk penggunaan harian';
    case GpsBatteryMode.powerSaver:
      return 'Menghemat baterai saat kendaraan parkir lama';
  }
}

/// Share GPS Live Location Modal with duration picker, QR card, and revoke CTA.
Future<void> showGpsShareLocationModal({
  required BuildContext context,
  required GpsShareLinkEntity? activeShareLink,
  required ValueChanged<GpsShareDuration> onCreateLink,
  required VoidCallback onRevokeLink,
}) {
  var selectedDuration =
      activeShareLink?.duration ?? GpsShareDuration.oneHour;

  return NineBottomSheet.show<void>(
    context: context,
    title: 'Bagikan Lokasi GPS',
    child: StatefulBuilder(
      builder: (sheetCtx, setSheetState) {
        if (activeShareLink != null) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              NineDynamicQrCard(
                title: 'Tautan Lokasi Aktif',
                subtitle:
                    'Berlaku ${activeShareLink.duration.label} • Scan QR atau salin tautan',
                codeLabel: activeShareLink.token,
                qrChild: SizedBox(
                  width: 168,
                  height: 168,
                  child: QrImageView(
                    data: activeShareLink.shareUrl,
                    eyeStyle: const QrEyeStyle(color: AppColors.obsidian),
                    dataModuleStyle: const QrDataModuleStyle(
                      color: AppColors.obsidian,
                    ),
                  ),
                ),
                footerAction: Column(
                  children: [
                    NineButton.obsidian(
                      text: 'Salin Tautan Lokasi',
                      block: true,
                      leadingIcon: const Icon(TablerIcons.copy, size: 16),
                      onPressed: () {
                        unawaited(
                          Clipboard.setData(
                            ClipboardData(text: activeShareLink.shareUrl),
                          ),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Tautan lokasi GPS disalin.'),
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: AppSpacing.space2),
                    NineButton(
                      text: 'Cabut Akses Lokasi',
                      block: true,
                      variant: NineButtonVariant.secondary,
                      leadingIcon: const Icon(TablerIcons.ban, size: 16),
                      onPressed: () {
                        onRevokeLink();
                        unawaited(Navigator.of(sheetCtx).maybePop());
                      },
                    ),
                  ],
                ),
              ),
            ],
          );
        }

        return SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pilih durasi akses lokasi langsung untuk keluarga atau rekan Anda.',
                style: AppTextStyles.bodyCompact,
              ),
              const SizedBox(height: AppSpacing.space3),
              for (final duration in GpsShareDuration.values) ...[
                NineRadioSelectionTile(
                  title: duration.label,
                  subtitle: 'Akses otomatis berakhir setelah ${duration.label}',
                  leading: const Icon(TablerIcons.clock),
                  selected: selectedDuration == duration,
                  onTap: () => setSheetState(() => selectedDuration = duration),
                ),
                const SizedBox(height: AppSpacing.space2),
              ],
              const SizedBox(height: AppSpacing.space2),
              NineButton.obsidian(
                text: 'Buat Tautan & QR Lokasi',
                block: true,
                leadingIcon: const Icon(TablerIcons.share, size: 16),
                onPressed: () {
                  onCreateLink(selectedDuration);
                  unawaited(Navigator.of(sheetCtx).maybePop());
                },
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// Geofence Saved Zones & Notification Rules Modal.
Future<void> showGeofenceRulesModal({
  required BuildContext context,
  required List<GeofenceZoneEntity> zones,
  required void Function(String zoneId, {bool? notifyEnter, bool? notifyExit})
      onToggleRule,
  required ValueChanged<String> onDeleteZone,
}) {
  final localZones = List<GeofenceZoneEntity>.from(zones);

  return NineBottomSheet.show<void>(
    context: context,
    title: 'Daftar Area & Aturan Notifikasi',
    child: StatefulBuilder(
      builder: (sheetCtx, setSheetState) {
        if (localZones.isEmpty) {
          return const NineEmptyState(
            title: 'Belum Ada Area Tersimpan',
            description:
                'Gambar minimal 3 titik pada peta untuk membuat area geofence.',
            icon: NineIconBox(
              icon: Icon(TablerIcons.polygon),
              size: NineSize.lg,
            ),
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < localZones.length; i++) ...[
              if (i > 0) const SizedBox(height: AppSpacing.space3),
              Container(
                padding: const EdgeInsets.all(AppSpacing.space3),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: AppRadius.mdRadius,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            localZones[i].name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.labelLarge,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            TablerIcons.trash,
                            size: 18,
                            color: AppColors.danger,
                          ),
                          tooltip: 'Hapus Area',
                          onPressed: () {
                            final zoneId = localZones[i].id;
                            setSheetState(() => localZones.removeAt(i));
                            onDeleteZone(zoneId);
                            if (localZones.isEmpty) {
                              unawaited(Navigator.of(sheetCtx).maybePop());
                            }
                          },
                        ),
                      ],
                    ),
                    NineSwitchTile(
                      value: localZones[i].notifyOnEnter,
                      cardSurface: false,
                      title: 'Notifikasi Masuk Area',
                      onChanged: (v) {
                        final zone = localZones[i];
                        setSheetState(
                          () => localZones[i] = zone.copyWith(notifyOnEnter: v),
                        );
                        onToggleRule(zone.id, notifyEnter: v);
                      },
                    ),
                    NineSwitchTile(
                      value: localZones[i].notifyOnExit,
                      cardSurface: false,
                      title: 'Notifikasi Keluar Area',
                      onChanged: (v) {
                        final zone = localZones[i];
                        setSheetState(
                          () => localZones[i] = zone.copyWith(notifyOnExit: v),
                        );
                        onToggleRule(zone.id, notifyExit: v);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    ),
  );
}

/// Dashcam Privacy & Parking Guard Settings Modal.
Future<void> showDashcamPrivacyModal({
  required BuildContext context,
  required bool audioMuted,
  required bool gpsStampHidden,
  required bool parkingGuardEnabled,
  required ValueChanged<bool> onAudioMutedChanged,
  required ValueChanged<bool> onGpsStampHiddenChanged,
  required ValueChanged<bool> onParkingGuardChanged,
}) {
  var muted = audioMuted;
  var hideGps = gpsStampHidden;
  var parking = parkingGuardEnabled;

  return NineBottomSheet.show<void>(
    context: context,
    title: 'Privasi & Mode Parkir Dashcam',
    child: StatefulBuilder(
      builder: (_, setSheetState) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NineSwitchTile(
              value: muted,
              title: 'Bisukan Mikrofon Kabin',
              subtitle: 'Tidak merekam percakapan di dalam kabin',
              onChanged: (val) {
                setSheetState(() => muted = val);
                onAudioMutedChanged(val);
              },
            ),
            const SizedBox(height: AppSpacing.space2),
            NineSwitchTile(
              value: hideGps,
              title: 'Sembunyikan Cap Kecepatan & GPS',
              subtitle: 'Menghapus watermark koordinat pada rekaman video',
              onChanged: (val) {
                setSheetState(() => hideGps = val);
                onGpsStampHiddenChanged(val);
              },
            ),
            const SizedBox(height: AppSpacing.space2),
            NineSwitchTile(
              value: parking,
              title: 'Mode Pengawas Parkir 24 Jam',
              subtitle: 'Otomatis merekam saat sensor G mendeteksi benturan',
              onChanged: (val) {
                setSheetState(() => parking = val);
                onParkingGuardChanged(val);
              },
            ),
          ],
        );
      },
    ),
  );
}

/// Media Clip Player Modal with Fullscreen Dialog option.
Future<void> showDashcamClipPlayerModal({
  required BuildContext context,
  required String title,
  required String timestamp,
  required String durationLabel,
  required String thumbnailAsset,
}) {
  return NineBottomSheet.show<void>(
    context: context,
    title: title,
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        NineVideoHeroCard(
          videoChild: Image.asset(thumbnailAsset, fit: BoxFit.cover),
          title: title,
          subtitle: '$timestamp • $durationLabel',
          isPlaying: true,
        ),
        const SizedBox(height: AppSpacing.space3),
        NineButton(
          text: 'Tampilkan Layar Penuh',
          block: true,
          variant: NineButtonVariant.secondary,
          leadingIcon: const Icon(TablerIcons.maximize, size: 16),
          onPressed: () {
            unawaited(Navigator.of(context).maybePop());
            unawaited(
              showDashcamFullscreenViewer(
                context: context,
                title: title,
                imageAsset: thumbnailAsset,
              ),
            );
          },
        ),
      ],
    ),
  );
}

/// Fullscreen live camera / clip viewer using solid obsidian stage.
Future<void> showDashcamFullscreenViewer({
  required BuildContext context,
  required String title,
  required String imageAsset,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: AppColors.obsidian,
    builder: (dialogCtx) => Scaffold(
      backgroundColor: AppColors.obsidian,
      body: SafeArea(
        child: Stack(
          children: [
            InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(
                child: Image.asset(imageAsset, fit: BoxFit.contain),
              ),
            ),
            Positioned(
              top: AppSpacing.space4,
              left: AppSpacing.space4,
              right: AppSpacing.space4,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.titleMedium.copyWith(
                        color: AppColors.textInverse,
                      ),
                    ),
                  ),
                  NineButton.smokedGlass(
                    iconOnly: true,
                    size: NineSize.sm,
                    icon: const Icon(TablerIcons.x, size: 18),
                    onPressed: () =>
                        unawaited(Navigator.of(dialogCtx).maybePop()),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
