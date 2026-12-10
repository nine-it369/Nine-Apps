import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/accessory_hub_entity.dart';
import '../repositories/i_accessories_repository.dart';

class GetAccessoryHubSummaryUseCase
    implements UseCase<AccessoryHubSummaryEntity, String?> {
  final IAccessoriesRepository repository;

  const GetAccessoryHubSummaryUseCase(this.repository);

  @override
  Future<Either<Failure, AccessoryHubSummaryEntity>> call(String? vehicleId) {
    return repository.getAccessoryHubSummary(vehicleId: vehicleId);
  }
}
