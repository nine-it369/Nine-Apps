import 'package:equatable/equatable.dart';
import '../../domain/entities/booking_entity.dart';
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
  final List<VariantEntity> variants;
  final List<VariantEntity> filteredVariants;
  final List<BookingEntity> activeBookings;
  final String selectedCategory;
  final String? errorMessage;

  const GarageLandingState({
    this.status = GarageLandingStatus.initial,
    this.workshops = const [],
    this.packages = const [],
    this.vouchers = const [],
    this.variants = const [],
    this.filteredVariants = const [],
    this.activeBookings = const [],
    this.selectedCategory = 'all',
    this.errorMessage,
  });

  GarageLandingState copyWith({
    GarageLandingStatus? status,
    List<WorkshopEntity>? workshops,
    List<PackageEntity>? packages,
    List<VoucherEntity>? vouchers,
    List<VariantEntity>? variants,
    List<VariantEntity>? filteredVariants,
    List<BookingEntity>? activeBookings,
    String? selectedCategory,
    String? errorMessage,
    bool clearError = false,
  }) {
    return GarageLandingState(
      status: status ?? this.status,
      workshops: workshops ?? this.workshops,
      packages: packages ?? this.packages,
      vouchers: vouchers ?? this.vouchers,
      variants: variants ?? this.variants,
      filteredVariants: filteredVariants ?? this.filteredVariants,
      activeBookings: activeBookings ?? this.activeBookings,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        workshops,
        packages,
        vouchers,
        variants,
        filteredVariants,
        activeBookings,
        selectedCategory,
        errorMessage,
      ];
}
