import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/booking_entity.dart';
import '../entities/booking_history_page_entity.dart';
import '../entities/garage_category_entity.dart';
import '../repositories/i_garage_repository.dart';

/// Param: page number (1-based).
class GetCustomerBookingsUseCase implements UseCase<BookingHistoryPageEntity, int> {
  final IGarageRepository repository;

  const GetCustomerBookingsUseCase(this.repository);

  @override
  Future<Either<Failure, BookingHistoryPageEntity>> call(int page) =>
      repository.getCustomerBookings(page: page);
}

/// Param: booking ticket.
class GetCustomerBookingDetailUseCase implements UseCase<BookingEntity, String> {
  final IGarageRepository repository;

  const GetCustomerBookingDetailUseCase(this.repository);

  @override
  Future<Either<Failure, BookingEntity>> call(String ticket) =>
      repository.getCustomerBookingDetail(ticket);
}

class GetGarageCategoriesUseCase implements UseCase<List<GarageCategoryEntity>, NoParams> {
  final IGarageRepository repository;

  const GetGarageCategoriesUseCase(this.repository);

  @override
  Future<Either<Failure, List<GarageCategoryEntity>>> call(NoParams params) =>
      repository.getCategories();
}
