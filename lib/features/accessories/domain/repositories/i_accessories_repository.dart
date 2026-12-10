import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/accessory_hub_entity.dart';

abstract class IAccessoriesRepository {
  Future<Either<Failure, AccessoryHubSummaryEntity>> getAccessoryHubSummary({
    String? vehicleId,
  });
}
