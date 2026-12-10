import 'package:equatable/equatable.dart';
import 'booking_entity.dart';

/// One page of `GET /customers/me/bookings` (backend page size is fixed).
class BookingHistoryPageEntity extends Equatable {
  final List<BookingEntity> items;
  final int page;
  final int totalPage;

  const BookingHistoryPageEntity({
    required this.items,
    required this.page,
    required this.totalPage,
  });

  bool get hasMore => page < totalPage;

  @override
  List<Object?> get props => [items, page, totalPage];
}
