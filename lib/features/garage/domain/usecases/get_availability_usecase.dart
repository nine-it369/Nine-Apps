import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/booking_availability_entity.dart';
import '../repositories/i_garage_repository.dart';

class GetAvailabilityParams {
  final int workshopId;
  final String bookingDate;

  /// Last day of the range, for jobs that may run over several days.
  final String? endDate;
  final String? excludeTicket;

  const GetAvailabilityParams({
    required this.workshopId,
    required this.bookingDate,
    this.endDate,
    this.excludeTicket,
  });
}

class GetAvailabilityUseCase implements UseCase<List<BookingAvailabilityEntity>, GetAvailabilityParams> {
  final IGarageRepository repository;

  GetAvailabilityUseCase(this.repository);

  @override
  Future<Either<Failure, List<BookingAvailabilityEntity>>> call(GetAvailabilityParams params) {
    return repository.getAvailability(
      workshopId: params.workshopId,
      bookingDate: params.bookingDate,
      endDate: params.endDate,
      excludeTicket: params.excludeTicket,
    );
  }
}
