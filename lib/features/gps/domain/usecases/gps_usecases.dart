import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/gps_entities.dart';
import '../repositories/i_gps_repository.dart';

class GetGpsOverviewUseCase implements UseCase<GpsOverviewEntity, NoParams> {
  final IGpsRepository repository;

  GetGpsOverviewUseCase(this.repository);

  @override
  Future<Either<Failure, GpsOverviewEntity>> call(NoParams params) =>
      repository.getGpsOverview();
}

class RefreshGpsTelemetryUseCase
    implements UseCase<GpsTelemetryEntity, NoParams> {
  final IGpsRepository repository;

  RefreshGpsTelemetryUseCase(this.repository);

  @override
  Future<Either<Failure, GpsTelemetryEntity>> call(NoParams params) =>
      repository.refreshTelemetry();
}

class SaveGeofenceZoneUseCase
    implements UseCase<GeofenceZoneEntity, GeofenceZoneEntity> {
  final IGpsRepository repository;

  SaveGeofenceZoneUseCase(this.repository);

  @override
  Future<Either<Failure, GeofenceZoneEntity>> call(GeofenceZoneEntity params) =>
      repository.saveGeofenceZone(params);
}

class CreateGpsShareLinkUseCase
    implements UseCase<GpsShareLinkEntity, GpsShareDuration> {
  final IGpsRepository repository;

  CreateGpsShareLinkUseCase(this.repository);

  @override
  Future<Either<Failure, GpsShareLinkEntity>> call(GpsShareDuration params) =>
      repository.createShareLink(params);
}

class RevokeGpsShareLinkUseCase implements UseCase<void, String> {
  final IGpsRepository repository;

  RevokeGpsShareLinkUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String token) =>
      repository.revokeShareLink(token);
}
