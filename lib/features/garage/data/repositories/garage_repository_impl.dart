import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/booking_availability_entity.dart';
import '../../domain/entities/booking_entity.dart';
import '../../domain/entities/booking_history_page_entity.dart';
import '../../domain/entities/booking_addon_item_entity.dart';
import '../../domain/entities/booking_variant_item_entity.dart';
import '../../domain/entities/garage_category_entity.dart';
import '../../domain/entities/package_entity.dart';
import '../../domain/entities/regency_entity.dart';
import '../../domain/entities/service_entity.dart';
import '../../domain/entities/variant_entity.dart';
import '../../domain/entities/voucher_entity.dart';
import '../../domain/entities/workshop_entity.dart';
import '../../domain/repositories/i_garage_repository.dart';
import '../datasources/garage_remote_datasource.dart';
import '../models/booking_model.dart';

class GarageRepositoryImpl implements IGarageRepository {
  final IGarageRemoteDataSource remoteDataSource;

  GarageRepositoryImpl(this.remoteDataSource);

  @override
  Future<Either<Failure, List<WorkshopEntity>>> getWorkshops() async {
    try {
      final result = await remoteDataSource.getWorkshops();
      return Either.right(result);
    } catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<ServiceEntity>>> getServices({String? vehicleType}) async {
    try {
      final result = await remoteDataSource.getServices(vehicleType: vehicleType);
      return Either.right(result);
    } catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<PackageEntity>>> getPackages({
    String? vehicleType,
    bool? isEv,
    int? workshopId,
    int? maxPages,
  }) async {
    try {
      final result = await remoteDataSource.getPackages(
        vehicleType: vehicleType,
        isEv: isEv,
        workshopId: workshopId,
        maxPages: maxPages,
      );
      return Either.right(result);
    } catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<VariantEntity>>> getVariants({
    int? workshopId,
    int? categoryId,
    String? search,
    String? vehicleType,
    bool? isEv,
    int? page,
    int? limit,
  }) async {
    try {
      final result = await remoteDataSource.getVariants(
        workshopId: workshopId,
        categoryId: categoryId,
        search: search,
        vehicleType: vehicleType,
        isEv: isEv,
        page: page,
        limit: limit,
      );
      return Either.right(result);
    } catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<RegencyEntity>>> searchRegencies(String query) async {
    try {
      final result = await remoteDataSource.searchRegencies(query);
      return Either.right(result);
    } catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<BookingAvailabilityEntity>>> getAvailability({
    required int workshopId,
    required String bookingDate,
    String? endDate,
    String? excludeTicket,
  }) async {
    try {
      final result = await remoteDataSource.getAvailability(
        workshopId: workshopId,
        bookingDate: bookingDate,
        endDate: endDate,
        excludeTicket: excludeTicket,
      );
      return Either.right(result);
    } catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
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
  }) async {
    try {
      await remoteDataSource.previewBooking(
        workshopId: workshopId,
        bookingDate: bookingDate,
        hour: hour,
        customerPhone: customerPhone,
        customerEmail: customerEmail,
        serviceIds: serviceIds,
        packageIds: packageIds,
        variantItems: variantItems,
        addonItems: addonItems,
        isEv: isEv,
      );
      return Either.right(null);
    } catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, void>> cancelPreviewBooking({
    required int workshopId,
    required String bookingDate,
    required String hour,
    required String customerPhone,
    String? customerEmail,
  }) async {
    try {
      await remoteDataSource.cancelPreviewBooking(
        workshopId: workshopId,
        bookingDate: bookingDate,
        hour: hour,
        customerPhone: customerPhone,
        customerEmail: customerEmail,
      );
      return Either.right(null);
    } catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, List<VoucherEntity>>> getAvailableVouchers({
    int? workshopId,
    String? date,
    String? time,
  }) async {
    try {
      final result = await remoteDataSource.getAvailableVouchers(
        workshopId: workshopId,
        date: date,
        time: time,
      );
      return Either.right(result);
    } catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, VoucherEntity>> claimVoucher(String code) async {
    try {
      return Either.right(await remoteDataSource.claimVoucher(code));
    } catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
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
  }) async {
    try {
      final result = await remoteDataSource.validateVoucher(
        voucherId: voucherId,
        vehicleType: vehicleType,
        bookingDate: bookingDate,
        hour: hour,
        isEv: isEv,
        workshopId: workshopId,
        serviceIds: serviceIds,
        packageIds: packageIds,
        variantItems: variantItems,
        addonItems: addonItems,
      );
      return Either.right(result);
    } catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, BookingEntity>> submitBooking(BookingEntity booking) async {
    try {
      final model = BookingModel.fromEntity(booking);
      final result = await remoteDataSource.submitBooking(model);
      return Either.right(result);
    } catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, BookingEntity>> updateBooking(String ticket, BookingEntity booking) async {
    try {
      final model = BookingModel.fromEntity(booking);
      final result = await remoteDataSource.updateBooking(ticket, model);
      return Either.right(result);
    } catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, BookingEntity>> getBookingByTicket(String ticket) async {
    try {
      final result = await remoteDataSource.getBookingByTicket(ticket);
      return Either.right(result);
    } on Object catch (e) {
      return Either.left(mapExceptionToFailure(e));
    }
  }

  @override
  Future<Either<Failure, BookingHistoryPageEntity>> getCustomerBookings({int page = 1}) =>
      _guard(
        () => remoteDataSource.getCustomerBookings(page: page),
        'Gagal memuat riwayat booking bengkel.',
      );

  @override
  Future<Either<Failure, BookingEntity>> getCustomerBookingDetail(String ticket) => _guard(
        () => remoteDataSource.getCustomerBookingDetail(ticket),
        'Gagal memuat detail reservasi.',
      );

  @override
  Future<Either<Failure, List<GarageCategoryEntity>>> getCategories() => _guard(
        remoteDataSource.getCategories,
        'Gagal memuat kategori produk bengkel.',
      );

  Future<Either<Failure, T>> _guard<T>(Future<T> Function() run, String fallback) async {
    try {
      return Either.right(await run());
    } on Object catch (e) {
      return Either.left(mapExceptionToFailure(e, fallback: fallback));
    }
  }
}
