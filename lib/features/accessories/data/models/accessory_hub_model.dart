import '../../domain/entities/accessory_hub_entity.dart';

class GpsDeviceSummaryModel extends GpsDeviceSummaryEntity {
  const GpsDeviceSummaryModel({
    required super.id,
    required super.name,
    required super.serial,
    required super.batteryPercent,
    required super.quotaRemainingMb,
    required super.isOnline,
    required super.lastAddress,
    required super.lastUpdatedAt,
  });

  factory GpsDeviceSummaryModel.fromJson(Map<String, dynamic> json) {
    return GpsDeviceSummaryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      serial: json['serial'] as String,
      batteryPercent: (json['battery_percent'] as num).toInt(),
      quotaRemainingMb: (json['quota_remaining_mb'] as num).toDouble(),
      isOnline: json['is_online'] as bool,
      lastAddress: json['last_address'] as String? ?? '',
      lastUpdatedAt: DateTime.parse(json['last_updated_at'] as String),
    );
  }
}

class DashcamDeviceSummaryModel extends DashcamDeviceSummaryEntity {
  const DashcamDeviceSummaryModel({
    required super.id,
    required super.name,
    required super.serial,
    required super.batteryPercent,
    required super.quotaRemainingMb,
    required super.isOnline,
    required super.storageUsedGb,
    required super.storageTotalGb,
  });

  factory DashcamDeviceSummaryModel.fromJson(Map<String, dynamic> json) {
    return DashcamDeviceSummaryModel(
      id: json['id'] as String,
      name: json['name'] as String,
      serial: json['serial'] as String,
      batteryPercent: (json['battery_percent'] as num).toInt(),
      quotaRemainingMb: (json['quota_remaining_mb'] as num).toDouble(),
      isOnline: json['is_online'] as bool,
      storageUsedGb: (json['storage_used_gb'] as num).toDouble(),
      storageTotalGb: (json['storage_total_gb'] as num).toDouble(),
    );
  }
}

class MaintenancePartModel extends MaintenancePartEntity {
  const MaintenancePartModel({
    required super.name,
    required super.wearRatio,
    required super.remainingKm,
  });

  factory MaintenancePartModel.fromJson(Map<String, dynamic> json) {
    return MaintenancePartModel(
      name: json['name'] as String,
      wearRatio: (json['wear_ratio'] as num).toDouble(),
      remainingKm: (json['remaining_km'] as num).toInt(),
    );
  }
}

class AccessoryHubSummaryModel extends AccessoryHubSummaryEntity {
  const AccessoryHubSummaryModel({
    required super.vehicleId,
    required super.vehicleName,
    required super.vehiclePlate,
    required super.odometerKm,
    required super.ledCount,
    super.gpsDevice,
    super.dashcamDevice,
    super.maintenanceParts,
  });

  factory AccessoryHubSummaryModel.fromJson(Map<String, dynamic> json) {
    final gps = json['gps_device'] as Map<String, dynamic>?;
    final dashcam = json['dashcam_device'] as Map<String, dynamic>?;
    final parts = json['maintenance_parts'] as List<dynamic>? ?? const [];

    return AccessoryHubSummaryModel(
      vehicleId: json['vehicle_id'] as String,
      vehicleName: json['vehicle_name'] as String,
      vehiclePlate: json['vehicle_plate'] as String,
      odometerKm: (json['odometer_km'] as num).toInt(),
      ledCount: (json['led_count'] as num?)?.toInt() ?? 0,
      gpsDevice: gps == null ? null : GpsDeviceSummaryModel.fromJson(gps),
      dashcamDevice: dashcam == null ? null : DashcamDeviceSummaryModel.fromJson(dashcam),
      maintenanceParts: parts
          .map((e) => MaintenancePartModel.fromJson(e as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
