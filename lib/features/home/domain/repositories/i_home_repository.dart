import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/driveclub_entity.dart';
import '../entities/global_search_entity.dart';
import '../entities/home_cockpit_entity.dart';

abstract class IHomeRepository {
  Future<Either<Failure, HomeCockpitSummaryEntity>> getHomeCockpit({String? vehicleId});

  Future<Either<Failure, HomeGpsSnapshotEntity>> refreshGpsSnapshot(String vehicleId);

  Future<Either<Failure, GlobalSearchCatalogEntity>> getSearchCatalog();

  Future<Either<Failure, DriveClubLeaderboardEntity>> getDriveClubLeaderboard();
}
