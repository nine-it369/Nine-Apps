import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/booking_entity.dart';
import '../../domain/entities/package_entity.dart';
import '../../domain/entities/variant_entity.dart';
import '../../domain/entities/voucher_entity.dart';
import '../../domain/usecases/get_customer_bookings_usecase.dart';
import '../../domain/usecases/get_packages_usecase.dart';
import '../../domain/usecases/get_variants_usecase.dart';
import '../../domain/usecases/get_vouchers_usecase.dart';
import '../../domain/usecases/get_workshops_usecase.dart';
import 'garage_landing_event.dart';
import 'garage_landing_state.dart';

class GarageLandingBloc extends Bloc<GarageLandingEvent, GarageLandingState> {
  static const List<(String key, String label)> categories = [
    ('all', 'Semua'),
    ('biled', 'BiLED Pro'),
    ('tembak', 'Lampu Tembak'),
    ('led', 'LED'),
    ('klakson', 'Klakson'),
    ('iot', 'IoT & GPS'),
    ('relay', 'Relay & Kabel'),
  ];

  final GetWorkshopsUseCase getWorkshopsUseCase;
  final GetPackagesUseCase getPackagesUseCase;
  final GetVouchersUseCase getVouchersUseCase;
  final GetVariantsUseCase getVariantsUseCase;
  final GetCustomerBookingsUseCase getCustomerBookingsUseCase;

  GarageLandingBloc({
    required this.getWorkshopsUseCase,
    required this.getPackagesUseCase,
    required this.getVouchersUseCase,
    required this.getVariantsUseCase,
    required this.getCustomerBookingsUseCase,
  }) : super(const GarageLandingState()) {
    on<LoadGarageLandingEvent>(_onLoad);
    on<SelectGarageCategoryEvent>(_onSelectCategory);
  }

  Future<void> _onLoad(
    LoadGarageLandingEvent event,
    Emitter<GarageLandingState> emit,
  ) async {
    emit(state.copyWith(status: GarageLandingStatus.loading, clearError: true));

    final workshopsRes = await getWorkshopsUseCase(const NoParams());
    final packagesRes = await getPackagesUseCase(const NoParams());
    final vouchersRes = await getVouchersUseCase(const GetVouchersParams());
    final variantsRes = await getVariantsUseCase(const GetVariantsParams(limit: 20));
    final bookingsRes = await getCustomerBookingsUseCase(const NoParams());

    final packages = packagesRes.fold((_) => const <PackageEntity>[], (r) => r);
    final vouchers = vouchersRes.fold((_) => const <VoucherEntity>[], (r) => r);
    final variants = variantsRes.fold((_) => const <VariantEntity>[], (r) => r);
    final bookings = bookingsRes.fold((_) => const <BookingEntity>[], (r) => r);

    workshopsRes.fold(
      (failure) {
        if (packages.isEmpty && variants.isEmpty && bookings.isEmpty) {
          emit(
            state.copyWith(
              status: GarageLandingStatus.error,
              errorMessage: failure.message,
            ),
          );
          return;
        }
        emit(
          state.copyWith(
            status: GarageLandingStatus.loaded,
            packages: packages,
            vouchers: vouchers,
            variants: variants,
            filteredVariants: _filterByCategory(variants, state.selectedCategory),
            activeBookings: _activeOnly(bookings),
            errorMessage: failure.message,
          ),
        );
      },
      (workshops) => emit(
        state.copyWith(
          status: GarageLandingStatus.loaded,
          workshops: workshops,
          packages: packages,
          vouchers: vouchers,
          variants: variants,
          filteredVariants: _filterByCategory(variants, state.selectedCategory),
          activeBookings: _activeOnly(bookings),
          clearError: true,
        ),
      ),
    );
  }

  void _onSelectCategory(
    SelectGarageCategoryEvent event,
    Emitter<GarageLandingState> emit,
  ) {
    emit(
      state.copyWith(
        selectedCategory: event.categoryKey,
        filteredVariants: _filterByCategory(state.variants, event.categoryKey),
      ),
    );
  }

  List<BookingEntity> _activeOnly(List<BookingEntity> all) {
    final active = <BookingEntity>[];
    for (final b in all) {
      final normalized = b.status.toLowerCase();
      if (normalized != 'completed' && normalized != 'cancelled') {
        active.add(b);
      }
    }
    return active;
  }

  /// Single-pass O(n) category filter (Agents.md §3.10).
  List<VariantEntity> _filterByCategory(List<VariantEntity> source, String key) {
    if (key == 'all') return source;
    final tokens = switch (key) {
      'biled' => const ['biled', 'projector', 'projie', 'foglamp'],
      'tembak' => const ['tembak', 'sorot', 'shooting', 'laser'],
      'led' => const ['led', 'drl', 'lamp', 'headlamp'],
      'klakson' => const ['klakson', 'horn'],
      'iot' => const ['gps', 'dashcam', 'iot', 'tracker'],
      'relay' => const ['relay', 'kabel', 'harness', 'switch'],
      _ => <String>[key],
    };
    final result = <VariantEntity>[];
    for (final item in source) {
      final haystack = '${item.productName} ${item.name}'.toLowerCase();
      if (tokens.any(haystack.contains)) result.add(item);
    }
    return result;
  }
}
