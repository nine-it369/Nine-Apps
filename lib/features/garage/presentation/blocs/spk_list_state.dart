import 'package:equatable/equatable.dart';
import '../../domain/entities/booking_entity.dart';
import 'spk_list_event.dart';

enum SpkListStatus { initial, loading, loaded, error }

class SpkListState extends Equatable {
  final SpkListStatus status;
  final List<BookingEntity> allBookings;
  final List<BookingEntity> filteredBookings;
  final SpkStatusFilter selectedFilter;
  final String? errorMessage;

  const SpkListState({
    this.status = SpkListStatus.initial,
    this.allBookings = const [],
    this.filteredBookings = const [],
    this.selectedFilter = SpkStatusFilter.all,
    this.errorMessage,
  });

  SpkListState copyWith({
    SpkListStatus? status,
    List<BookingEntity>? allBookings,
    List<BookingEntity>? filteredBookings,
    SpkStatusFilter? selectedFilter,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SpkListState(
      status: status ?? this.status,
      allBookings: allBookings ?? this.allBookings,
      filteredBookings: filteredBookings ?? this.filteredBookings,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        allBookings,
        filteredBookings,
        selectedFilter,
        errorMessage,
      ];
}
