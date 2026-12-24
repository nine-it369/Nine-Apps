import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/booking_availability_entity.dart';
import '../entities/booking_entity.dart';
import '../entities/booking_history_page_entity.dart';
import '../entities/booking_addon_item_entity.dart';
import '../entities/booking_variant_item_entity.dart';
import '../entities/garage_category_entity.dart';
import '../entities/package_entity.dart';
import '../entities/regency_entity.dart';
import '../entities/service_entity.dart';
import '../entities/variant_entity.dart';
import '../entities/voucher_entity.dart';
import '../entities/workshop_entity.dart';

abstract class IGarageRepository {
  Future<Either<Failure, List<WorkshopEntity>>> getWorkshops();
  Future<Either<Failure, List<ServiceEntity>>> getServices({String? vehicleType});
  Future<Either<Failure, List<PackageEntity>>> getPackages({
    String? vehicleType,
    bool? isEv,
    int? workshopId,
    int? maxPages,
  });
  Future<Either<Failure, List<VariantEntity>>> getVariants({
    int? workshopId,
    int? categoryId,
    String? search,
    String? vehicleType,
    bool? isEv,
    int? page,
    int? limit,
  });
  Future<Either<Failure, List<RegencyEntity>>> searchRegencies(String query);
  Future<Either<Failure, List<BookingAvailabilityEntity>>> getAvailability({
    required int workshopId,
    required String bookingDate,
    String? endDate,
    String? excludeTicket,
  });
  Future<Either<Failure, void>> previewBooking({
    required int workshopId,
    required String bookingDate,
    required String hour,
    required String customerPhone,
    String? customerEmail,
    required List<int> serviceIds,
    required List<int> packageIds,
    List<BookingVariantItemEntity> variantItems = const [],
    List<BookingAddonItemEntity> addonItems = const [],
    required bool isEv,
  });
  Future<Either<Failure, void>> cancelPreviewBooking({
    required int workshopId,
    required String bookingDate,
    required String hour,
    required String customerPhone,
    String? customerEmail,
  });
  Future<Either<Failure, List<VoucherEntity>>> getAvailableVouchers({
    int? workshopId,
    String? date,
    String? time,
  });
  Future<Either<Failure, VoucherEntity>> claimVoucher(String code);
  Future<Either<Failure, VoucherValidationResultEntity>> validateVoucher({
    required int voucherId,
    required String vehicleType,
    required String bookingDate,
    required String hour,
    required bool isEv,
    required int workshopId,
    required List<int> serviceIds,
    required List<int> packageIds,
    List<BookingVariantItemEntity> variantItems = const [],
    List<BookingAddonItemEntity> addonItems = const [],
  });
  Future<Either<Failure, BookingEntity>> submitBooking(BookingEntity booking);
  Future<Either<Failure, BookingEntity>> updateBooking(String ticket, BookingEntity booking);
  Future<Either<Failure, BookingEntity>> getBookingByTicket(String ticket);
  Future<Either<Failure, BookingHistoryPageEntity>> getCustomerBookings({int page = 1});
  Future<Either<Failure, BookingEntity>> getCustomerBookingDetail(String ticket);
  Future<Either<Failure, List<GarageCategoryEntity>>> getCategories();
}
