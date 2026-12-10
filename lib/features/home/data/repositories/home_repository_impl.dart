import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/driveclub_entity.dart';
import '../../domain/entities/global_search_entity.dart';
import '../../domain/entities/home_cockpit_entity.dart';
import '../../domain/repositories/i_home_repository.dart';
import '../datasources/home_data_source.dart';

class HomeRepositoryImpl implements IHomeRepository {
  final IHomeDataSource dataSource;

  const HomeRepositoryImpl(this.dataSource);

  @override
  Future<Either<Failure, HomeCockpitSummaryEntity>> getHomeCockpit({String? vehicleId}) =>
      _guard(
        () async => (await dataSource.fetchHomeCockpit(vehicleId: vehicleId)).toEntity(),
        'Gagal memuat ringkasan kokpit kendaraan.',
      );

  @override
  Future<Either<Failure, HomeGpsSnapshotEntity>> refreshGpsSnapshot(String vehicleId) =>
      _guard(
        () async => (await dataSource.refreshGpsSnapshot(vehicleId)).toEntity(),
        'Gagal memperbarui lokasi GPS kendaraan.',
      );

  @override
  Future<Either<Failure, GlobalSearchCatalogEntity>> getSearchCatalog() => _guard(
        () async => (await dataSource.fetchSearchCatalog()).toEntity(),
        'Gagal memuat katalog pencarian Nine.',
      );

  @override
  Future<Either<Failure, DriveClubLeaderboardEntity>> getDriveClubLeaderboard() => _guard(
        () async => (await dataSource.fetchDriveClubLeaderboard()).toEntity(),
        'Gagal memuat klasemen Nine DriveClub.',
      );

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run, String fallback) async {
    try {
      return Either.right(await run());
    } on Object catch (e) {
      return Either.left(mapExceptionToFailure(e, fallback: fallback));
    }
  }
}
