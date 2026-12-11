import 'package:equatable/equatable.dart';

enum GeofenceCategory { all, school, building, mall, residential }

enum GpsBatteryMode { performance, balanced, powerSaver }

enum GpsShareDuration {
  fifteenMin(minutes: 15, label: '15 Menit'),
  oneHour(minutes: 60, label: '1 Jam'),
  sixHours(minutes: 360, label: '6 Jam'),
  twentyFourHours(minutes: 1440, label: '24 Jam');

  const GpsShareDuration({
    required this.minutes,
    required this.label,
  });

  final int minutes;
  final String label;
}

class GeofencePointEntity extends Equatable {
  /// Normalized canvas coordinates (`0.0..1.0`).
  final double x;
  final double y;

  const GeofencePointEntity({required this.x, required this.y});

  @override
  List<Object?> get props => [x, y];
}

class GeofenceZoneEntity extends Equatable {
  final String id;
  final String name;
  final GeofenceCategory category;
  final List<GeofencePointEntity> points;
  final bool notifyOnEnter;
  final bool notifyOnExit;
  final bool isActive;

  const GeofenceZoneEntity({
    required this.id,
    required this.name,
    required this.category,
    required this.points,
    this.notifyOnEnter = true,
    this.notifyOnExit = true,
    this.isActive = true,
  });

  GeofenceZoneEntity copyWith({
    String? name,
    List<GeofencePointEntity>? points,
    bool? notifyOnEnter,
    bool? notifyOnExit,
    bool? isActive,
  }) {
    return GeofenceZoneEntity(
      id: id,
      name: name ?? this.name,
      category: category,
      points: points ?? this.points,
      notifyOnEnter: notifyOnEnter ?? this.notifyOnEnter,
      notifyOnExit: notifyOnExit ?? this.notifyOnExit,
      isActive: isActive ?? this.isActive,
    );
  }

  @override
  List<Object?> get props => [
        id,
        name,
        category,
        points,
        notifyOnEnter,
        notifyOnExit,
        isActive,
      ];
}

class GeofenceLandmarkEntity extends Equatable {
  final String id;
  final String name;
  final String address;
  final GeofenceCategory category;
  final List<GeofencePointEntity> defaultPolygon;

  const GeofenceLandmarkEntity({
    required this.id,
    required this.name,
    required this.address,
    required this.category,
    required this.defaultPolygon,
  });

  @override
  List<Object?> get props => [id, name, address, category, defaultPolygon];
}

class GpsTripWaypointEntity extends Equatable {
  final double x;
  final double y;
  final int speedKmh;
  final String roadName;
  final String timeLabel;

  const GpsTripWaypointEntity({
    required this.x,
    required this.y,
    required this.speedKmh,
    required this.roadName,
    required this.timeLabel,
  });

  @override
  List<Object?> get props => [x, y, speedKmh, roadName, timeLabel];
}

class GpsTripHistoryEntity extends Equatable {
  final String id;
  final String dayLabel;
  final String startTimeLabel;
  final String endTimeLabel;
  final double distanceKm;
  final int durationMinutes;
  final int maxSpeedKmh;
  final List<GpsTripWaypointEntity> waypoints;

  const GpsTripHistoryEntity({
    required this.id,
    required this.dayLabel,
    required this.startTimeLabel,
    required this.endTimeLabel,
    required this.distanceKm,
    required this.durationMinutes,
    required this.maxSpeedKmh,
    required this.waypoints,
  });

  @override
  List<Object?> get props => [
        id,
        dayLabel,
        startTimeLabel,
        endTimeLabel,
        distanceKm,
        durationMinutes,
        maxSpeedKmh,
        waypoints,
      ];
}

class GpsShareLinkEntity extends Equatable {
  final String token;
  final String shareUrl;
  final GpsShareDuration duration;
  final DateTime expiresAt;
  final bool isActive;

  const GpsShareLinkEntity({
    required this.token,
    required this.shareUrl,
    required this.duration,
    required this.expiresAt,
    this.isActive = true,
  });

  @override
  List<Object?> get props => [token, shareUrl, duration, expiresAt, isActive];
}

class GpsTelemetryEntity extends Equatable {
  final String deviceId;
  final String deviceName;
  final String serial;
  final String vehicleName;
  final String plateNumber;
  final bool isOnline;
  final int speedKmh;
  final int batteryPercent;
  final GpsBatteryMode batteryMode;
  final double quotaRemainingMb;
  final double quotaTotalMb;
  final double latitude;
  final double longitude;
  final String address;
  final String activeZoneName;
  final bool isInsideZone;
  final int satelliteCount;
  final DateTime lastUpdatedAt;

  const GpsTelemetryEntity({
    required this.deviceId,
    required this.deviceName,
    required this.serial,
    required this.vehicleName,
    required this.plateNumber,
    required this.isOnline,
    required this.speedKmh,
    required this.batteryPercent,
    this.batteryMode = GpsBatteryMode.balanced,
    required this.quotaRemainingMb,
    required this.quotaTotalMb,
    required this.latitude,
    required this.longitude,
    required this.address,
    required this.activeZoneName,
    required this.isInsideZone,
    required this.satelliteCount,
    required this.lastUpdatedAt,
  });

  double get quotaUsedRatio {
    if (quotaTotalMb <= 0) return 0;
    return ((quotaTotalMb - quotaRemainingMb) / quotaTotalMb).clamp(0.0, 1.0);
  }

  GpsTelemetryEntity copyWith({
    GpsBatteryMode? batteryMode,
    String? activeZoneName,
    DateTime? lastUpdatedAt,
  }) {
    return GpsTelemetryEntity(
      deviceId: deviceId,
      deviceName: deviceName,
      serial: serial,
      vehicleName: vehicleName,
      plateNumber: plateNumber,
      isOnline: isOnline,
      speedKmh: speedKmh,
      batteryPercent: batteryPercent,
      batteryMode: batteryMode ?? this.batteryMode,
      quotaRemainingMb: quotaRemainingMb,
      quotaTotalMb: quotaTotalMb,
      latitude: latitude,
      longitude: longitude,
      address: address,
      activeZoneName: activeZoneName ?? this.activeZoneName,
      isInsideZone: isInsideZone,
      satelliteCount: satelliteCount,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
    );
  }

  @override
  List<Object?> get props => [
        deviceId,
        deviceName,
        serial,
        vehicleName,
        plateNumber,
        isOnline,
        speedKmh,
        batteryPercent,
        batteryMode,
        quotaRemainingMb,
        quotaTotalMb,
        latitude,
        longitude,
        address,
        activeZoneName,
        isInsideZone,
        satelliteCount,
        lastUpdatedAt,
      ];
}

class GpsOverviewEntity extends Equatable {
  final GpsTelemetryEntity telemetry;
  final List<GeofenceZoneEntity> zones;
  final List<GeofenceLandmarkEntity> landmarks;
  final List<GpsTripHistoryEntity> trips;

  const GpsOverviewEntity({
    required this.telemetry,
    required this.zones,
    required this.landmarks,
    required this.trips,
  });

  @override
  List<Object?> get props => [telemetry, zones, landmarks, trips];
}
