import 'package:equatable/equatable.dart';
import '../../domain/entities/booking_entity.dart';
import 'spk_list_event.dart';

enum SpkListStatus { initial, loading, loaded, error, signedOut }

class SpkListState extends Equatable {
  final SpkListStatus status;
  final List<BookingEntity> allBookings;
  final List<BookingEntity> filteredBookings;
  final SpkStatusFilter selectedFilter;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;

  const SpkListState({
    this.status = SpkListStatus.initial,
    this.allBookings = const [],
    this.filteredBookings = const [],
    this.selectedFilter = SpkStatusFilter.all,
    this.page = 0,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  SpkListState copyWith({
    SpkListStatus? status,
    List<BookingEntity>? allBookings,
    List<BookingEntity>? filteredBookings,
    SpkStatusFilter? selectedFilter,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SpkListState(
      status: status ?? this.status,
      allBookings: allBookings ?? this.allBookings,
      filteredBookings: filteredBookings ?? this.filteredBookings,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        allBookings,
        filteredBookings,
        selectedFilter,
        page,
        hasMore,
        isLoadingMore,
        errorMessage,
      ];
}
