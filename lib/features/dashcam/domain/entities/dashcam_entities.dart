import 'package:equatable/equatable.dart';

enum DashcamCameraAngle { front, rear }

enum DashcamClipCategory { all, screenshot, emergency, parking, trip }

class DashcamClipEntity extends Equatable {
  final String id;
  final String title;
  final DashcamClipCategory category;
  final String timestampLabel;
  final String durationLabel;
  final String thumbnailAsset;
  final double sizeMb;
  final DashcamCameraAngle cameraAngle;

  const DashcamClipEntity({
    required this.id,
    required this.title,
    required this.category,
    required this.timestampLabel,
    required this.durationLabel,
    required this.thumbnailAsset,
    required this.sizeMb,
    this.cameraAngle = DashcamCameraAngle.front,
  });

  @override
  List<Object?> get props => [
        id,
        title,
        category,
        timestampLabel,
        durationLabel,
        thumbnailAsset,
        sizeMb,
        cameraAngle,
      ];
}

class DashcamStatusEntity extends Equatable {
  final String deviceId;
  final String deviceName;
  final String serial;
  final String vehicleName;
  final bool isOnline;
  final int batteryPercent;
  final double storageUsedGb;
  final double storageTotalGb;
  final double quotaRemainingMb;
  final double quotaTotalMb;
  final bool privacyAudioMuted;
  final bool privacyGpsStampHidden;
  final bool parkingGuardEnabled;
  final List<DashcamClipEntity> clips;

  const DashcamStatusEntity({
    required this.deviceId,
    required this.deviceName,
    required this.serial,
    required this.vehicleName,
    required this.isOnline,
    required this.batteryPercent,
    required this.storageUsedGb,
    required this.storageTotalGb,
    required this.quotaRemainingMb,
    required this.quotaTotalMb,
    this.privacyAudioMuted = false,
    this.privacyGpsStampHidden = false,
    this.parkingGuardEnabled = true,
    this.clips = const [],
  });

  double get storageUsedRatio =>
      storageTotalGb > 0 ? (storageUsedGb / storageTotalGb).clamp(0.0, 1.0) : 0;

  DashcamStatusEntity copyWith({
    bool? privacyAudioMuted,
    bool? privacyGpsStampHidden,
    bool? parkingGuardEnabled,
    List<DashcamClipEntity>? clips,
  }) {
    return DashcamStatusEntity(
      deviceId: deviceId,
      deviceName: deviceName,
      serial: serial,
      vehicleName: vehicleName,
      isOnline: isOnline,
      batteryPercent: batteryPercent,
      storageUsedGb: storageUsedGb,
      storageTotalGb: storageTotalGb,
      quotaRemainingMb: quotaRemainingMb,
      quotaTotalMb: quotaTotalMb,
      privacyAudioMuted: privacyAudioMuted ?? this.privacyAudioMuted,
      privacyGpsStampHidden:
          privacyGpsStampHidden ?? this.privacyGpsStampHidden,
      parkingGuardEnabled: parkingGuardEnabled ?? this.parkingGuardEnabled,
      clips: clips ?? this.clips,
    );
  }

  @override
  List<Object?> get props => [
        deviceId,
        deviceName,
        serial,
        vehicleName,
        isOnline,
        batteryPercent,
        storageUsedGb,
        storageTotalGb,
        quotaRemainingMb,
        quotaTotalMb,
        privacyAudioMuted,
        privacyGpsStampHidden,
        parkingGuardEnabled,
        clips,
      ];
}
