import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/accessory_hub_entity.dart';

abstract class IAccessoriesRepository {
  Future<Either<Failure, AccessoryHubSummaryEntity>> getAccessoryHubSummary({
    String? vehicleId,
  });

  Future<Either<Failure, List<String>>> getPairingVehicles();

  Future<Either<Failure, PairedAccessoryItemEntity>> lookupPairingDevice({
    required PairingDeviceKind kind,
    required String imei,
    required String vehicleName,
  });
}
