import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/booking_entity.dart';
import '../../domain/entities/booking_history_page_entity.dart';
import '../../domain/entities/garage_category_entity.dart';
import '../../domain/entities/package_entity.dart';
import '../../domain/entities/variant_entity.dart';
import '../../domain/entities/voucher_entity.dart';
import '../../domain/entities/workshop_entity.dart';
import '../../domain/usecases/get_customer_bookings_usecase.dart';
import '../../domain/usecases/get_packages_usecase.dart';
import '../../domain/usecases/get_variants_usecase.dart';
import '../../domain/usecases/get_vouchers_usecase.dart';
import '../../domain/usecases/get_workshops_usecase.dart';
import 'garage_landing_event.dart';
import 'garage_landing_state.dart';

class GarageLandingBloc extends Bloc<GarageLandingEvent, GarageLandingState> {
  static const _partialFailureMessage =
      'Sebagian informasi bengkel belum dapat dimuat.';

  final GetWorkshopsUseCase getWorkshopsUseCase;
  final GetPackagesUseCase getPackagesUseCase;
  final GetVouchersUseCase getVouchersUseCase;
  final GetVariantsUseCase getVariantsUseCase;
  final GetGarageCategoriesUseCase getCategoriesUseCase;
  final GetCustomerBookingsUseCase getCustomerBookingsUseCase;

  GarageLandingBloc({
    required this.getWorkshopsUseCase,
    required this.getPackagesUseCase,
    required this.getVouchersUseCase,
    required this.getVariantsUseCase,
    required this.getCategoriesUseCase,
    required this.getCustomerBookingsUseCase,
  }) : super(const GarageLandingState()) {
    on<LoadGarageLandingEvent>(_onLoad);
    on<SelectGarageCategoryEvent>(_onSelectCategory);
  }

  Future<void> _onLoad(LoadGarageLandingEvent event, Emitter<GarageLandingState> emit) async {
    emit(state.copyWith(status: GarageLandingStatus.loading, clearError: true));

    // Independent requests run in parallel (Agents.md §3.10).
    final (workshopsRes, packagesRes, vouchersRes, variantsRes, categoriesRes, bookingsRes) =
        await (
      getWorkshopsUseCase(const NoParams()),
      getPackagesUseCase(const NoParams()),
      getVouchersUseCase(const GetVouchersParams()),
      getVariantsUseCase(const GetVariantsParams(limit: 20)),
      getCategoriesUseCase(const NoParams()),
      getCustomerBookingsUseCase(1),
    ).wait;

    final workshops = workshopsRes.fold((_) => const <WorkshopEntity>[], (r) => r);
    final packages = packagesRes.fold((_) => const <PackageEntity>[], (r) => r);
    final vouchers = vouchersRes.fold((_) => const <VoucherEntity>[], (r) => r);
    final variants = variantsRes.fold((_) => const <VariantEntity>[], (r) => r);
    final categories = categoriesRes.fold((_) => const <GarageCategoryEntity>[], (r) => r);
    final bookingsFailure = bookingsRes.fold<Failure?>((f) => f, (_) => null);
    final bookings = bookingsRes.fold(
      (_) => const <BookingEntity>[],
      (BookingHistoryPageEntity page) => page.items,
    );
    final requiresLogin = bookingsFailure?.code == 401;

    if (workshops.isEmpty && packages.isEmpty && variants.isEmpty && bookings.isEmpty) {
      emit(
        state.copyWith(
          status: GarageLandingStatus.error,
          errorMessage: workshopsRes.fold((f) => f.message, (_) => _partialFailureMessage),
        ),
      );
      return;
    }

    final partialFailure = workshopsRes.isLeft ||
        packagesRes.isLeft ||
        variantsRes.isLeft ||
        (bookingsFailure != null && !requiresLogin);

    emit(
      GarageLandingState(
        status: GarageLandingStatus.loaded,
        workshops: workshops,
        packages: packages,
        vouchers: vouchers,
        categories: categories,
        variants: variants,
        filteredVariants: _filterByCategory(variants, state.selectedCategoryId),
        activeBookings: [
          for (final b in bookings)
            if (b.bookingStatus.isActive) b,
        ],
        selectedCategoryId: state.selectedCategoryId,
        bookingsRequireLogin: requiresLogin,
        errorMessage: partialFailure ? _partialFailureMessage : null,
      ),
    );
  }

  void _onSelectCategory(SelectGarageCategoryEvent event, Emitter<GarageLandingState> emit) {
    emit(
      state.copyWith(
        selectedCategoryId: () => event.categoryId,
        filteredVariants: _filterByCategory(state.variants, event.categoryId),
      ),
    );
  }

  /// Single-pass O(n) filter on the backend `category_id` (Agents.md §3.10).
  static List<VariantEntity> _filterByCategory(List<VariantEntity> source, int? categoryId) {
    if (categoryId == null) return source;
    return [
      for (final item in source)
        if (item.categoryId == categoryId) item,
    ];
  }
}
