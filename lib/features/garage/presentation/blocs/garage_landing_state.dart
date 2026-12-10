import 'package:equatable/equatable.dart';
import '../../domain/entities/booking_entity.dart';
import '../../domain/entities/garage_category_entity.dart';
import '../../domain/entities/package_entity.dart';
import '../../domain/entities/variant_entity.dart';
import '../../domain/entities/voucher_entity.dart';
import '../../domain/entities/workshop_entity.dart';

enum GarageLandingStatus { initial, loading, loaded, error }

class GarageLandingState extends Equatable {
  final GarageLandingStatus status;
  final List<WorkshopEntity> workshops;
  final List<PackageEntity> packages;
  final List<VoucherEntity> vouchers;
  final List<GarageCategoryEntity> categories;
  final List<VariantEntity> variants;
  final List<VariantEntity> filteredVariants;
  final List<BookingEntity> activeBookings;
  final int? selectedCategoryId;

  /// `true` when booking history needs a signed-in customer (HTTP 401).
  final bool bookingsRequireLogin;

  /// Fatal error (nothing could be loaded) or a partial-load notice.
  final String? errorMessage;

  const GarageLandingState({
    this.status = GarageLandingStatus.initial,
    this.workshops = const [],
    this.packages = const [],
    this.vouchers = const [],
    this.categories = const [],
    this.variants = const [],
    this.filteredVariants = const [],
    this.activeBookings = const [],
    this.selectedCategoryId,
    this.bookingsRequireLogin = false,
    this.errorMessage,
  });

  GarageLandingState copyWith({
    GarageLandingStatus? status,
    List<WorkshopEntity>? workshops,
    List<PackageEntity>? packages,
    List<VoucherEntity>? vouchers,
    List<GarageCategoryEntity>? categories,
    List<VariantEntity>? variants,
    List<VariantEntity>? filteredVariants,
    List<BookingEntity>? activeBookings,
    int? Function()? selectedCategoryId,
    bool? bookingsRequireLogin,
    String? errorMessage,
    bool clearError = false,
  }) {
    return GarageLandingState(
      status: status ?? this.status,
      workshops: workshops ?? this.workshops,
      packages: packages ?? this.packages,
      vouchers: vouchers ?? this.vouchers,
      categories: categories ?? this.categories,
      variants: variants ?? this.variants,
      filteredVariants: filteredVariants ?? this.filteredVariants,
      activeBookings: activeBookings ?? this.activeBookings,
      selectedCategoryId:
          selectedCategoryId != null ? selectedCategoryId() : this.selectedCategoryId,
      bookingsRequireLogin: bookingsRequireLogin ?? this.bookingsRequireLogin,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        workshops,
        packages,
        vouchers,
        categories,
        variants,
        filteredVariants,
        activeBookings,
        selectedCategoryId,
        bookingsRequireLogin,
        errorMessage,
      ];
}
