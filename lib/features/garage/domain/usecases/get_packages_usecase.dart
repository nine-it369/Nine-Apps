import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/package_entity.dart';
import '../repositories/i_garage_repository.dart';

class GetPackagesParams {
  final String? vehicleType;
  final bool? isEv;
  final int? workshopId;

  /// Stops after this many backend pages; null loads the whole catalog.
  final int? maxPages;

  const GetPackagesParams({this.vehicleType, this.isEv, this.workshopId, this.maxPages});
}

class GetPackagesUseCase implements UseCase<List<PackageEntity>, GetPackagesParams> {
  final IGarageRepository repository;
  GetPackagesUseCase(this.repository);

  @override
  Future<Either<Failure, List<PackageEntity>>> call(GetPackagesParams params) {
    return repository.getPackages(
      vehicleType: params.vehicleType,
      isEv: params.isEv,
      workshopId: params.workshopId,
      maxPages: params.maxPages,
    );
  }
}
