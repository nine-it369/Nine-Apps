import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/booking_entity.dart';
import '../../domain/entities/booking_status.dart';
import '../../domain/usecases/get_customer_bookings_usecase.dart';
import 'spk_list_event.dart';
import 'spk_list_state.dart';

class SpkListBloc extends Bloc<SpkListEvent, SpkListState> {
  final GetCustomerBookingsUseCase getCustomerBookingsUseCase;

  SpkListBloc({required this.getCustomerBookingsUseCase}) : super(const SpkListState()) {
    on<LoadSpkListEvent>(_onLoad);
    on<LoadMoreSpkListEvent>(_onLoadMore);
    on<SelectSpkFilterEvent>(_onSelectFilter);
  }

  Future<void> _onLoad(LoadSpkListEvent event, Emitter<SpkListState> emit) async {
    emit(state.copyWith(status: SpkListStatus.loading, clearError: true));
    final result = await getCustomerBookingsUseCase(1);
    result.fold(
      (failure) => emit(
        failure.code == 401
            ? state.copyWith(status: SpkListStatus.signedOut)
            : state.copyWith(status: SpkListStatus.error, errorMessage: failure.message),
      ),
      (page) => emit(
        state.copyWith(
          status: SpkListStatus.loaded,
          allBookings: page.items,
          filteredBookings: _filter(page.items, state.selectedFilter),
          page: page.page,
          hasMore: page.hasMore,
          clearError: true,
        ),
      ),
    );
  }

  Future<void> _onLoadMore(LoadMoreSpkListEvent event, Emitter<SpkListState> emit) async {
    if (!state.hasMore || state.isLoadingMore) return;
    emit(state.copyWith(isLoadingMore: true, clearError: true));
    final result = await getCustomerBookingsUseCase(state.page + 1);
    result.fold(
      (failure) => emit(state.copyWith(isLoadingMore: false, errorMessage: failure.message)),
      (page) {
        final all = [...state.allBookings, ...page.items];
        emit(
          state.copyWith(
            allBookings: all,
            filteredBookings: _filter(all, state.selectedFilter),
            page: page.page,
            hasMore: page.hasMore,
            isLoadingMore: false,
          ),
        );
      },
    );
  }

  void _onSelectFilter(SelectSpkFilterEvent event, Emitter<SpkListState> emit) {
    emit(
      state.copyWith(
        selectedFilter: event.filter,
        filteredBookings: _filter(state.allBookings, event.filter),
      ),
    );
  }

  /// Single-pass O(n) status filter (Agents.md §3.10) on the domain status.
  static List<BookingEntity> _filter(List<BookingEntity> source, SpkStatusFilter filter) {
    if (filter == SpkStatusFilter.all) return source;
    return [
      for (final booking in source)
        if (_matches(booking.bookingStatus, filter)) booking,
    ];
  }

  static bool _matches(BookingStatus status, SpkStatusFilter filter) => switch (filter) {
        SpkStatusFilter.all => true,
        SpkStatusFilter.pending => status == BookingStatus.pending,
        SpkStatusFilter.confirmed =>
          status == BookingStatus.confirmed || status == BookingStatus.inProgress,
        SpkStatusFilter.completed => status == BookingStatus.completed,
        SpkStatusFilter.cancelled =>
          status == BookingStatus.cancelled || status == BookingStatus.noShow,
      };
}
