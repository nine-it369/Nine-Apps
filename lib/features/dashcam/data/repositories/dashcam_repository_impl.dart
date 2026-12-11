import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/dashcam_entities.dart';
import '../../domain/repositories/i_dashcam_repository.dart';
import '../datasources/dashcam_data_source.dart';

class DashcamRepositoryImpl implements IDashcamRepository {
  final IDashcamDataSource dataSource;

  const DashcamRepositoryImpl(this.dataSource);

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
  Future<Either<Failure, DashcamStatusEntity>> getDashcamStatus() => _guard(
        dataSource.getDashcamStatus,
        fallback: 'Gagal memuat status Nine Dashcam 4K.',
      );

  @override
  Future<Either<Failure, DashcamClipEntity>> captureSnapshot(
    DashcamCameraAngle angle,
  ) =>
      _guard(
        () => dataSource.captureSnapshot(angle),
        fallback: 'Gagal mengambil foto snapshot dashcam.',
      );
}
