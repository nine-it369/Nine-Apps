import 'package:equatable/equatable.dart';

enum AccessoryCategory { all, led, gps, dashcam, components }

enum PairingDeviceKind { gps, dashcam, smartLed }

/// Newly paired IoT accessory registered via Pairing Stepper.
class PairedAccessoryItemEntity extends Equatable {
  final String id;
  final PairingDeviceKind kind;
  final String name;
  final String imeiOrSerial;
  final String vehicleName;

  const PairedAccessoryItemEntity({
    required this.id,
    required this.kind,
    required this.name,
    required this.imeiOrSerial,
    required this.vehicleName,
  });

  @override
  List<Object?> get props => [id, kind, name, imeiOrSerial, vehicleName];
}

/// Domain entities hold raw values only. All display text (units, relative
/// time, status labels) is formatted in the presentation layer.
class GpsDeviceSummaryEntity extends Equatable {
  final String id;
  final String name;
  final String serial;
  final int batteryPercent;
  final double quotaRemainingMb;
  final bool isOnline;
  final String lastAddress;
  final DateTime lastUpdatedAt;

  const GpsDeviceSummaryEntity({
    required this.id,
    required this.name,
    required this.serial,
    required this.batteryPercent,
    required this.quotaRemainingMb,
    required this.isOnline,
    required this.lastAddress,
    required this.lastUpdatedAt,
  });

  @override
  List<Object?> get props => [
        id,
        name,
        serial,
        batteryPercent,
        quotaRemainingMb,
        isOnline,
        lastAddress,
        lastUpdatedAt,
      ];
}

class DashcamDeviceSummaryEntity extends Equatable {
  final String id;
  final String name;
  final String serial;
  final int batteryPercent;
  final double quotaRemainingMb;
  final bool isOnline;
  final double storageUsedGb;
  final double storageTotalGb;

  const DashcamDeviceSummaryEntity({
    required this.id,
    required this.name,
    required this.serial,
    required this.batteryPercent,
    required this.quotaRemainingMb,
    required this.isOnline,
    required this.storageUsedGb,
    required this.storageTotalGb,
  });

  @override
  List<Object?> get props => [
        id,
        name,
        serial,
        batteryPercent,
        quotaRemainingMb,
        isOnline,
        storageUsedGb,
        storageTotalGb,
      ];
}

class MaintenancePartEntity extends Equatable {
  /// Wear ratio at or above this value means the part needs service.
  static const double serviceThreshold = 0.9;

  final String name;

  /// 0.0 (new) to 1.0 (end of service life).
  final double wearRatio;
  final int remainingKm;

  const MaintenancePartEntity({
    required this.name,
    required this.wearRatio,
    required this.remainingKm,
  });

  bool get needsService => wearRatio >= serviceThreshold;

  @override
  List<Object?> get props => [name, wearRatio, remainingKm];
}

class AccessoryHubSummaryEntity extends Equatable {
  final String vehicleId;
  final String vehicleName;
  final String vehiclePlate;
  final int odometerKm;
  final int ledCount;
  final GpsDeviceSummaryEntity? gpsDevice;
  final DashcamDeviceSummaryEntity? dashcamDevice;
  final List<MaintenancePartEntity> maintenanceParts;
  final List<PairedAccessoryItemEntity> extraPairedDevices;

  const AccessoryHubSummaryEntity({
    required this.vehicleId,
    required this.vehicleName,
    required this.vehiclePlate,
    required this.odometerKm,
    required this.ledCount,
    this.gpsDevice,
    this.dashcamDevice,
    this.maintenanceParts = const [],
    this.extraPairedDevices = const [],
  });

  int get gpsCount =>
      (gpsDevice == null ? 0 : 1) +
      extraPairedDevices
          .where((d) => d.kind == PairingDeviceKind.gps)
          .length;

  int get dashcamCount =>
      (dashcamDevice == null ? 0 : 1) +
      extraPairedDevices
          .where((d) => d.kind == PairingDeviceKind.dashcam)
          .length;

  int get totalLedCount =>
      ledCount +
      extraPairedDevices
          .where((d) => d.kind == PairingDeviceKind.smartLed)
          .length;

  int get totalDevicesCount => totalLedCount + gpsCount + dashcamCount;

  AccessoryHubSummaryEntity copyWith({
    List<MaintenancePartEntity>? maintenanceParts,
    List<PairedAccessoryItemEntity>? extraPairedDevices,
  }) {
    return AccessoryHubSummaryEntity(
      vehicleId: vehicleId,
      vehicleName: vehicleName,
      vehiclePlate: vehiclePlate,
      odometerKm: odometerKm,
      ledCount: ledCount,
      gpsDevice: gpsDevice,
      dashcamDevice: dashcamDevice,
      maintenanceParts: maintenanceParts ?? this.maintenanceParts,
      extraPairedDevices: extraPairedDevices ?? this.extraPairedDevices,
    );
  }

  @override
  List<Object?> get props => [
        vehicleId,
        vehicleName,
        vehiclePlate,
        odometerKm,
        ledCount,
        gpsDevice,
        dashcamDevice,
        maintenanceParts,
        extraPairedDevices,
      ];
}
