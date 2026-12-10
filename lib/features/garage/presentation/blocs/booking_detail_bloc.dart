import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/booking_entity.dart';
import '../../domain/usecases/get_customer_bookings_usecase.dart';

enum BookingDetailStatus { initial, loading, loaded, error }

class BookingDetailState extends Equatable {
  final BookingDetailStatus status;
  final BookingEntity? booking;
  final String? errorMessage;

  const BookingDetailState({
    this.status = BookingDetailStatus.initial,
    this.booking,
    this.errorMessage,
  });

  @override
  List<Object?> get props => [status, booking, errorMessage];
}

abstract class BookingDetailEvent extends Equatable {
  const BookingDetailEvent();

  @override
  List<Object?> get props => [];
}

/// Opens the detail of a booking from the history list. The list item is shown
/// immediately; the full detail (`GET /customers/me/bookings/:ticket`) replaces it.
class LoadBookingDetailEvent extends BookingDetailEvent {
  final BookingEntity summary;

  const LoadBookingDetailEvent(this.summary);

  @override
  List<Object?> get props => [summary];
}

class BookingDetailBloc extends Bloc<BookingDetailEvent, BookingDetailState> {
  final GetCustomerBookingDetailUseCase getDetailUseCase;

  BookingDetailBloc({required this.getDetailUseCase}) : super(const BookingDetailState()) {
    on<LoadBookingDetailEvent>(_onLoad);
  }

  Future<void> _onLoad(LoadBookingDetailEvent event, Emitter<BookingDetailState> emit) async {
    final ticket = event.summary.bookingTicket;
    if (ticket == null || ticket.isEmpty) {
      emit(BookingDetailState(status: BookingDetailStatus.loaded, booking: event.summary));
      return;
    }
    emit(BookingDetailState(status: BookingDetailStatus.loading, booking: event.summary));
    final result = await getDetailUseCase(ticket);
    result.fold(
      (failure) => emit(
        BookingDetailState(
          status: BookingDetailStatus.error,
          booking: event.summary,
          errorMessage: failure.message,
        ),
      ),
      (detail) => emit(BookingDetailState(status: BookingDetailStatus.loaded, booking: detail)),
    );
  }
}
