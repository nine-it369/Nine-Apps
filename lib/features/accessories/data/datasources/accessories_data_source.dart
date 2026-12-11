import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/accessory_hub_entity.dart';
import '../models/accessory_hub_model.dart';

abstract class IAccessoriesDataSource {
  Future<AccessoryHubSummaryModel> getAccessoryHubSummary({String? vehicleId});
  Future<List<String>> getPairingVehicles();
  Future<PairedAccessoryItemEntity> lookupPairingDevice({
    required PairingDeviceKind kind,
    required String imei,
    required String vehicleName,
  });
}

/// Active in `staging`/`prod` until the real IoT Gateway API is deployed.
/// Never fabricates demo telemetry or paired hardware in non-dev builds
/// (review-fase-2 §6.5 & Agents.md §3.9).
class AccessoriesUnavailableDataSource implements IAccessoriesDataSource {
  const AccessoriesUnavailableDataSource();

  static const _unavailableMessage =
      'Layanan Aksesoris IoT sedang dalam persiapan aktivasi backend.';

  @override
  Future<AccessoryHubSummaryModel> getAccessoryHubSummary({
    String? vehicleId,
  }) =>
      Future.error(const FeatureUnavailableException(_unavailableMessage));

  @override
  Future<List<String>> getPairingVehicles() =>
      Future.error(const FeatureUnavailableException(_unavailableMessage));

  @override
  Future<PairedAccessoryItemEntity> lookupPairingDevice({
    required PairingDeviceKind kind,
    required String imei,
    required String vehicleName,
  }) =>
      Future.error(const FeatureUnavailableException(_unavailableMessage));
}

/// Demo data source used strictly in `dev` flavor until IoT Gateway is live.
class AccessoriesDemoDataSource implements IAccessoriesDataSource {
  final DateTime Function() _now;

  AccessoriesDemoDataSource({DateTime Function()? now})
      : _now = now ?? DateTime.now;

  static const List<String> _demoVehicles = [
    'Honda HR-V • B 1999 NNE',
    'Toyota Innova Zenix • L 1888 NINE',
  ];

  @override
  Future<List<String>> getPairingVehicles() async => _demoVehicles;

  @override
  Future<PairedAccessoryItemEntity> lookupPairingDevice({
    required PairingDeviceKind kind,
    required String imei,
    required String vehicleName,
  }) async {
    final deviceName = switch (kind) {
      PairingDeviceKind.gps => 'Nine GPS 4G Tracker',
      PairingDeviceKind.dashcam => 'Nine Dashcam 4K Dual',
      PairingDeviceKind.smartLed => 'Nine Smart LED Matrix',
    };
    return PairedAccessoryItemEntity(
      id: 'paired-${_now().millisecondsSinceEpoch}',
      kind: kind,
      name: deviceName,
      imeiOrSerial: imei,
      vehicleName: vehicleName,
    );
  }

  @override
  Future<AccessoryHubSummaryModel> getAccessoryHubSummary({
    String? vehicleId,
  }) async {
    final lastUpdate = _now().subtract(const Duration(seconds: 3));

    return AccessoryHubSummaryModel.fromJson({
      'vehicle_id': vehicleId ?? 'hrv-01',
      'vehicle_name': 'Honda HR-V',
      'vehicle_plate': 'B 1999 NNE',
      'odometer_km': 14820,
      'led_count': 2,
      'gps_device': {
        'id': 'gps-01',
        'name': 'Nine GPS',
        'serial': '9F4A-99812',
        'battery_percent': 92,
        'quota_remaining_mb': 18.4,
        'is_online': true,
        'last_address': 'Jl. Mayjen Sungkono 178, Surabaya Barat',
        'last_updated_at': lastUpdate.toIso8601String(),
      },
      'dashcam_device': {
        'id': 'dashcam-01',
        'name': 'Nine Dashcam 4K',
        'serial': '4C-9902',
        'battery_percent': 85,
        'quota_remaining_mb': 1228.8,
        'is_online': true,
        'storage_used_gb': 86.4,
        'storage_total_gb': 128,
      },
      'maintenance_parts': [
        {'name': 'V-Belt', 'wear_ratio': 0.59, 'remaining_km': 10180},
        {'name': 'Oli Mesin', 'wear_ratio': 0.96, 'remaining_km': 180},
        {'name': 'Kampas Rem', 'wear_ratio': 0.49, 'remaining_km': 15180},
      ],
    });
  }
}
