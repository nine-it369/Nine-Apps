import '../../domain/entities/gps_entities.dart';

class GpsTelemetryModel extends GpsTelemetryEntity {
  const GpsTelemetryModel({
    required super.deviceId,
    required super.deviceName,
    required super.serial,
    required super.vehicleName,
    required super.plateNumber,
    required super.isOnline,
    required super.speedKmh,
    required super.batteryPercent,
    super.batteryMode,
    required super.quotaRemainingMb,
    required super.quotaTotalMb,
    required super.latitude,
    required super.longitude,
    required super.address,
    required super.activeZoneName,
    required super.isInsideZone,
    required super.satelliteCount,
    required super.lastUpdatedAt,
  });

  factory GpsTelemetryModel.fromJson(Map<String, dynamic> json) {
    final rawDate = json['last_updated_at']?.toString();
    return GpsTelemetryModel(
      deviceId: json['device_id']?.toString() ?? '',
      deviceName: json['device_name']?.toString() ?? 'Nine GPS',
      serial: json['serial']?.toString() ?? '',
      vehicleName: json['vehicle_name']?.toString() ?? '',
      plateNumber: json['plate_number']?.toString() ?? '',
      isOnline: json['is_online'] as bool? ?? false,
      speedKmh: (json['speed_kmh'] as num?)?.toInt() ?? 0,
      batteryPercent: (json['battery_percent'] as num?)?.toInt() ?? 0,
      quotaRemainingMb: (json['quota_remaining_mb'] as num?)?.toDouble() ?? 0,
      quotaTotalMb: (json['quota_total_mb'] as num?)?.toDouble() ?? 100,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      address: json['address']?.toString() ?? '',
      activeZoneName: json['active_zone_name']?.toString() ?? '',
      isInsideZone: json['is_inside_zone'] as bool? ?? true,
      satelliteCount: (json['satellite_count'] as num?)?.toInt() ?? 0,
      lastUpdatedAt:
          rawDate != null ? (DateTime.tryParse(rawDate) ?? DateTime.now()) : DateTime.now(),
    );
  }
}
