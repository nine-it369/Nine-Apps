import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/booking_entity.dart';
import '../repositories/i_garage_repository.dart';

class GetCustomerBookingsUseCase implements UseCase<List<BookingEntity>, NoParams> {
  final IGarageRepository repository;

  const GetCustomerBookingsUseCase(this.repository);

  @override
  Future<Either<Failure, List<BookingEntity>>> call(NoParams params) =>
      repository.getCustomerBookings();
}
