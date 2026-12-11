import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/gps_entities.dart';

abstract class IGpsRepository {
  Future<Either<Failure, GpsOverviewEntity>> getGpsOverview();
  Future<Either<Failure, GpsTelemetryEntity>> refreshTelemetry();
  Future<Either<Failure, GeofenceZoneEntity>> saveGeofenceZone(
    GeofenceZoneEntity zone,
  );
  Future<Either<Failure, GpsShareLinkEntity>> createShareLink(
    GpsShareDuration duration,
  );
  Future<Either<Failure, void>> revokeShareLink(String token);
}
