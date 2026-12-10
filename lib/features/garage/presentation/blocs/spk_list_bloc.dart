import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/booking_entity.dart';
import '../../domain/usecases/get_customer_bookings_usecase.dart';
import 'spk_list_event.dart';
import 'spk_list_state.dart';

class SpkListBloc extends Bloc<SpkListEvent, SpkListState> {
  final GetCustomerBookingsUseCase getCustomerBookingsUseCase;

  SpkListBloc({required this.getCustomerBookingsUseCase}) : super(const SpkListState()) {
    on<LoadSpkListEvent>(_onLoad);
    on<SelectSpkFilterEvent>(_onSelectFilter);
  }

  Future<void> _onLoad(
    LoadSpkListEvent event,
    Emitter<SpkListState> emit,
  ) async {
    emit(state.copyWith(status: SpkListStatus.loading, clearError: true));
    final result = await getCustomerBookingsUseCase(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(status: SpkListStatus.error, errorMessage: failure.message),
      ),
      (bookings) => emit(
        state.copyWith(
          status: SpkListStatus.loaded,
          allBookings: bookings,
          filteredBookings: _filter(bookings, state.selectedFilter),
          clearError: true,
        ),
      ),
    );
  }

  void _onSelectFilter(
    SelectSpkFilterEvent event,
    Emitter<SpkListState> emit,
  ) {
    emit(
      state.copyWith(
        selectedFilter: event.filter,
        filteredBookings: _filter(state.allBookings, event.filter),
      ),
    );
  }

  /// Single-pass O(n) status filter (Agents.md §3.10).
  List<BookingEntity> _filter(List<BookingEntity> source, SpkStatusFilter filter) {
    if (filter == SpkStatusFilter.all) return source;
    final results = <BookingEntity>[];
    for (final booking in source) {
      if (_matchesStatus(booking.status, filter)) {
        results.add(booking);
      }
    }
    return results;
  }

  bool _matchesStatus(String rawStatus, SpkStatusFilter filter) {
    final s = rawStatus.toLowerCase();
    return switch (filter) {
      SpkStatusFilter.all => true,
      SpkStatusFilter.pending => s == 'pending' || s == 'draft' || s == 'slot_locked',
      SpkStatusFilter.confirmed =>
        s == 'confirmed' || s == 'checked_in' || s == 'in_progress',
      SpkStatusFilter.completed => s == 'completed' || s == 'done',
    };
  }
}
