import '../models/accessory_hub_model.dart';

abstract class IAccessoriesDataSource {
  Future<AccessoryHubSummaryModel> getAccessoryHubSummary({String? vehicleId});
}

/// Demo data source used until the IoT Gateway endpoint is available.
///
/// It goes through the same JSON → Model path as a real API source, so
/// replacing it with an HTTP implementation does not touch Domain or UI.
class AccessoriesDemoDataSource implements IAccessoriesDataSource {
  final DateTime Function() _now;

  AccessoriesDemoDataSource({DateTime Function()? now}) : _now = now ?? DateTime.now;

  @override
  Future<AccessoryHubSummaryModel> getAccessoryHubSummary({String? vehicleId}) async {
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
