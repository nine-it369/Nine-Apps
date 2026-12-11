import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/dashcam_entities.dart';

abstract class IDashcamRepository {
  Future<Either<Failure, DashcamStatusEntity>> getDashcamStatus();
  Future<Either<Failure, DashcamClipEntity>> captureSnapshot(
    DashcamCameraAngle angle,
  );
}
