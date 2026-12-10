import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/driveclub_entity.dart';
import '../entities/global_search_entity.dart';
import '../entities/home_cockpit_entity.dart';
import '../repositories/i_home_repository.dart';

class GetHomeCockpitUseCase implements UseCase<HomeCockpitSummaryEntity, String?> {
  final IHomeRepository repository;

  const GetHomeCockpitUseCase(this.repository);

  @override
  Future<Either<Failure, HomeCockpitSummaryEntity>> call(String? vehicleId) =>
      repository.getHomeCockpit(vehicleId: vehicleId);
}

class RefreshHomeGpsUseCase implements UseCase<HomeGpsSnapshotEntity, String> {
  final IHomeRepository repository;

  const RefreshHomeGpsUseCase(this.repository);

  @override
  Future<Either<Failure, HomeGpsSnapshotEntity>> call(String vehicleId) =>
      repository.refreshGpsSnapshot(vehicleId);
}

class GetGlobalSearchCatalogUseCase implements UseCase<GlobalSearchCatalogEntity, NoParams> {
  final IHomeRepository repository;

  const GetGlobalSearchCatalogUseCase(this.repository);

  @override
  Future<Either<Failure, GlobalSearchCatalogEntity>> call(NoParams params) =>
      repository.getSearchCatalog();
}

class GetDriveClubLeaderboardUseCase implements UseCase<DriveClubLeaderboardEntity, NoParams> {
  final IHomeRepository repository;

  const GetDriveClubLeaderboardUseCase(this.repository);

  @override
  Future<Either<Failure, DriveClubLeaderboardEntity>> call(NoParams params) =>
      repository.getDriveClubLeaderboard();
}
