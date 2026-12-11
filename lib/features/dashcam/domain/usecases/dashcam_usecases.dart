import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/dashcam_entities.dart';
import '../repositories/i_dashcam_repository.dart';

class GetDashcamStatusUseCase
    implements UseCase<DashcamStatusEntity, NoParams> {
  final IDashcamRepository repository;

  GetDashcamStatusUseCase(this.repository);

  @override
  Future<Either<Failure, DashcamStatusEntity>> call(NoParams params) =>
      repository.getDashcamStatus();
}

class CaptureDashcamSnapshotUseCase
    implements UseCase<DashcamClipEntity, DashcamCameraAngle> {
  final IDashcamRepository repository;

  CaptureDashcamSnapshotUseCase(this.repository);

  @override
  Future<Either<Failure, DashcamClipEntity>> call(DashcamCameraAngle params) =>
      repository.captureSnapshot(params);
}
