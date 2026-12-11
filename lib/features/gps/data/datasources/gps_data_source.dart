import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/gps_entities.dart';
import '../models/gps_models.dart';

abstract class IGpsDataSource {
  Future<GpsOverviewEntity> getGpsOverview();
  Future<GpsTelemetryEntity> refreshTelemetry();
  Future<GeofenceZoneEntity> saveGeofenceZone(GeofenceZoneEntity zone);
  Future<GpsShareLinkEntity> createShareLink(GpsShareDuration duration);
  Future<void> revokeShareLink(String token);
}

/// Active in `staging`/`prod` until the live GPS IoT Gateway is deployed.
class GpsUnavailableDataSource implements IGpsDataSource {
  const GpsUnavailableDataSource();

  static const _unavailableMessage =
      'Layanan GPS IoT real-time sedang dalam persiapan integrasi backend.';

  @override
  Future<GpsOverviewEntity> getGpsOverview() =>
      Future.error(const FeatureUnavailableException(_unavailableMessage));

  @override
  Future<GpsTelemetryEntity> refreshTelemetry() =>
      Future.error(const FeatureUnavailableException(_unavailableMessage));

  @override
  Future<GeofenceZoneEntity> saveGeofenceZone(GeofenceZoneEntity zone) =>
      Future.error(const FeatureUnavailableException(_unavailableMessage));

  @override
  Future<GpsShareLinkEntity> createShareLink(GpsShareDuration duration) =>
      Future.error(const FeatureUnavailableException(_unavailableMessage));

  @override
  Future<void> revokeShareLink(String token) =>
      Future.error(const FeatureUnavailableException(_unavailableMessage));
}

/// Dev-only demo data source matching Q4 Planning GPS Telemetry prototype.
class GpsDemoDataSource implements IGpsDataSource {
  final DateTime Function() _now;
  final List<GeofenceZoneEntity> _savedZones;

  GpsDemoDataSource({DateTime Function()? now})
      : _now = now ?? DateTime.now,
        _savedZones = [
          const GeofenceZoneEntity(
            id: 'geo-1',
            name: 'Gudang Barat (Surabaya)',
            category: GeofenceCategory.building,
            points: [
              GeofencePointEntity(x: 0.24, y: 0.26),
              GeofencePointEntity(x: 0.72, y: 0.26),
              GeofencePointEntity(x: 0.72, y: 0.68),
              GeofencePointEntity(x: 0.24, y: 0.68),
            ],
          ),
        ];

  GpsTelemetryModel _buildTelemetry() {
    return GpsTelemetryModel.fromJson({
      'device_id': 'gps-01',
      'device_name': 'Nine GPS 4G',
      'serial': '9F4A-99812',
      'vehicle_name': 'Honda HR-V',
      'plate_number': 'B 1999 NNE',
      'is_online': true,
      'speed_kmh': 42,
      'battery_percent': 92,
      'quota_remaining_mb': 18.4,
      'quota_total_mb': 100.0,
      'latitude': -7.289166,
      'longitude': 112.712485,
      'address': 'Jl. Mayjen Sungkono 178, Surabaya Barat',
      'active_zone_name': _savedZones.isNotEmpty
          ? _savedZones.first.name
          : 'Area Bebas',
      'is_inside_zone': true,
      'satellite_count': 14,
      'last_updated_at': _now().toIso8601String(),
    });
  }

  static const List<GeofenceLandmarkEntity> _landmarks = [
    GeofenceLandmarkEntity(
      id: 'lm-school',
      name: 'SMA Negeri 5 Surabaya',
      address: 'Jl. Kusuma Bangsa No. 21',
      category: GeofenceCategory.school,
      defaultPolygon: [
        GeofencePointEntity(x: 0.28, y: 0.28),
        GeofencePointEntity(x: 0.70, y: 0.28),
        GeofencePointEntity(x: 0.70, y: 0.64),
        GeofencePointEntity(x: 0.28, y: 0.64),
      ],
    ),
    GeofenceLandmarkEntity(
      id: 'lm-building',
      name: 'Nine AutoSeries HQ',
      address: 'Jl. Mayjen Sungkono 178',
      category: GeofenceCategory.building,
      defaultPolygon: [
        GeofencePointEntity(x: 0.24, y: 0.26),
        GeofencePointEntity(x: 0.72, y: 0.26),
        GeofencePointEntity(x: 0.72, y: 0.68),
        GeofencePointEntity(x: 0.24, y: 0.68),
      ],
    ),
    GeofenceLandmarkEntity(
      id: 'lm-mall',
      name: 'Pakuwon Mall Surabaya',
      address: 'Jl. Mayjend Jonosewojo No. 2',
      category: GeofenceCategory.mall,
      defaultPolygon: [
        GeofencePointEntity(x: 0.20, y: 0.30),
        GeofencePointEntity(x: 0.78, y: 0.30),
        GeofencePointEntity(x: 0.78, y: 0.72),
        GeofencePointEntity(x: 0.20, y: 0.72),
      ],
    ),
    GeofenceLandmarkEntity(
      id: 'lm-housing',
      name: 'Darmo Permai Residensial',
      address: 'Dukuh Pakis, Surabaya Barat',
      category: GeofenceCategory.residential,
      defaultPolygon: [
        GeofencePointEntity(x: 0.26, y: 0.24),
        GeofencePointEntity(x: 0.68, y: 0.24),
        GeofencePointEntity(x: 0.74, y: 0.66),
        GeofencePointEntity(x: 0.26, y: 0.66),
      ],
    ),
  ];

  static const List<GpsTripHistoryEntity> _trips = [
    GpsTripHistoryEntity(
      id: 'trip-today',
      dayLabel: 'Hari Ini',
      startTimeLabel: '07:40 WIB',
      endTimeLabel: '08:25 WIB',
      distanceKm: 14.8,
      durationMinutes: 45,
      maxSpeedKmh: 78,
      waypoints: [
        GpsTripWaypointEntity(
          x: 0.18,
          y: 0.74,
          speedKmh: 24,
          roadName: 'Garasi Darmo Permai',
          timeLabel: '07:40 WIB',
        ),
        GpsTripWaypointEntity(
          x: 0.38,
          y: 0.56,
          speedKmh: 52,
          roadName: 'Jl. HR Muhammad',
          timeLabel: '07:55 WIB',
        ),
        GpsTripWaypointEntity(
          x: 0.62,
          y: 0.44,
          speedKmh: 78,
          roadName: 'Tol Satelit - Waru',
          timeLabel: '08:10 WIB',
        ),
        GpsTripWaypointEntity(
          x: 0.80,
          y: 0.28,
          speedKmh: 18,
          roadName: 'Nine Garage Mayjen Sungkono',
          timeLabel: '08:25 WIB',
        ),
      ],
    ),
    GpsTripHistoryEntity(
      id: 'trip-yesterday',
      dayLabel: 'Kemarin',
      startTimeLabel: '16:15 WIB',
      endTimeLabel: '17:08 WIB',
      distanceKm: 22.4,
      durationMinutes: 53,
      maxSpeedKmh: 84,
      waypoints: [
        GpsTripWaypointEntity(
          x: 0.78,
          y: 0.30,
          speedKmh: 30,
          roadName: 'Jl. Mayjen Sungkono',
          timeLabel: '16:15 WIB',
        ),
        GpsTripWaypointEntity(
          x: 0.50,
          y: 0.50,
          speedKmh: 84,
          roadName: 'Jl. Ahmad Yani',
          timeLabel: '16:40 WIB',
        ),
        GpsTripWaypointEntity(
          x: 0.22,
          y: 0.72,
          speedKmh: 20,
          roadName: 'Darmo Permai',
          timeLabel: '17:08 WIB',
        ),
      ],
    ),
    GpsTripHistoryEntity(
      id: 'trip-sat',
      dayLabel: 'Sabtu',
      startTimeLabel: '09:10 WIB',
      endTimeLabel: '10:20 WIB',
      distanceKm: 31.2,
      durationMinutes: 70,
      maxSpeedKmh: 92,
      waypoints: [
        GpsTripWaypointEntity(
          x: 0.20,
          y: 0.70,
          speedKmh: 35,
          roadName: 'Darmo Permai',
          timeLabel: '09:10 WIB',
        ),
        GpsTripWaypointEntity(
          x: 0.54,
          y: 0.36,
          speedKmh: 92,
          roadName: 'Tol Surabaya - Gempol',
          timeLabel: '09:45 WIB',
        ),
        GpsTripWaypointEntity(
          x: 0.84,
          y: 0.62,
          speedKmh: 28,
          roadName: 'Pakuwon City',
          timeLabel: '10:20 WIB',
        ),
      ],
    ),
  ];

  @override
  Future<GpsOverviewEntity> getGpsOverview() async {
    return GpsOverviewEntity(
      telemetry: _buildTelemetry(),
      zones: List<GeofenceZoneEntity>.unmodifiable(_savedZones),
      landmarks: _landmarks,
      trips: _trips,
    );
  }

  @override
  Future<GpsTelemetryEntity> refreshTelemetry() async => _buildTelemetry();

  @override
  Future<GeofenceZoneEntity> saveGeofenceZone(GeofenceZoneEntity zone) async {
    final idx = _savedZones.indexWhere((z) => z.id == zone.id);
    if (idx >= 0) {
      _savedZones[idx] = zone;
    } else {
      _savedZones.add(zone);
    }
    return zone;
  }

  @override
  Future<GpsShareLinkEntity> createShareLink(GpsShareDuration duration) async {
    final now = _now();
    final ts = now.millisecondsSinceEpoch.toString();
    final suffix =
        ts.length > 6 ? ts.substring(ts.length - 6) : ts.padLeft(6, '0');
    final shareCode = 'NINE-GPS-$suffix';
    return GpsShareLinkEntity(
      token: shareCode,
      shareUrl: 'https://track.nine.co.id/live/$shareCode',
      duration: duration,
      expiresAt: now.add(Duration(minutes: duration.minutes)),
    );
  }

  @override
  Future<void> revokeShareLink(String token) async {}
}
