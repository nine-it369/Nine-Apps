import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/gps_entities.dart';
import '../../domain/repositories/i_gps_repository.dart';
import '../datasources/gps_data_source.dart';

class GpsRepositoryImpl implements IGpsRepository {
  final IGpsDataSource dataSource;

  const GpsRepositoryImpl(this.dataSource);

  Future<Either<Failure, T>> _guard<T>(
    Future<T> Function() action, {
    required String fallback,
  }) async {
    try {
      return Either.right(await action());
    } on Object catch (e) {
      return Either.left(mapExceptionToFailure(e, fallback: fallback));
    }
  }

  @override
  Future<Either<Failure, GpsOverviewEntity>> getGpsOverview() => _guard(
        dataSource.getGpsOverview,
        fallback: 'Gagal memuat telemetri GPS kendaraan.',
      );

  @override
  Future<Either<Failure, GpsTelemetryEntity>> refreshTelemetry() => _guard(
        dataSource.refreshTelemetry,
        fallback: 'Gagal memperbarui posisi GPS.',
      );

  @override
  Future<Either<Failure, GeofenceZoneEntity>> saveGeofenceZone(
    GeofenceZoneEntity zone,
  ) =>
      _guard(
        () => dataSource.saveGeofenceZone(zone),
        fallback: 'Gagal menyimpan area geofence.',
      );

  @override
  Future<Either<Failure, GpsShareLinkEntity>> createShareLink(
    GpsShareDuration duration,
  ) =>
      _guard(
        () => dataSource.createShareLink(duration),
        fallback: 'Gagal membuat tautan berbagi lokasi.',
      );

  @override
  Future<Either<Failure, void>> revokeShareLink(String token) => _guard(
        () => dataSource.revokeShareLink(token),
        fallback: 'Gagal mencabut akses lokasi.',
      );
}
