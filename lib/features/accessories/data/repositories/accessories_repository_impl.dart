import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/accessory_hub_entity.dart';
import '../../domain/repositories/i_accessories_repository.dart';
import '../datasources/accessories_data_source.dart';

class AccessoriesRepositoryImpl implements IAccessoriesRepository {
  final IAccessoriesDataSource dataSource;

  const AccessoriesRepositoryImpl(this.dataSource);

  @override
  Future<Either<Failure, AccessoryHubSummaryEntity>> getAccessoryHubSummary({
    String? vehicleId,
  }) async {
    try {
      return Either.right(await dataSource.getAccessoryHubSummary(vehicleId: vehicleId));
    } catch (e) {
      return Either.left(
        mapExceptionToFailure(
          e,
          fallback: 'Gagal memuat daftar aksesoris terpasang. Silakan coba lagi.',
        ),
      );
    }
  }
}
