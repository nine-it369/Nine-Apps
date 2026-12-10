/// Booking lifecycle as defined by the backend
/// (`internal/garage/domain/booking/booking.go`). Single source of truth for
/// "active" and "reschedulable" rules (code-layering: rules live in domain).
enum BookingStatus {
  pending,
  confirmed,
  inProgress,
  completed,
  cancelled,
  noShow,
  unknown;

  static BookingStatus fromRaw(String raw) => switch (raw.trim().toLowerCase()) {
        'pending' || 'draft' || 'slot_locked' => BookingStatus.pending,
        'confirmed' || 'checked_in' => BookingStatus.confirmed,
        'in_progress' => BookingStatus.inProgress,
        'completed' || 'done' => BookingStatus.completed,
        'cancelled' || 'canceled' => BookingStatus.cancelled,
        'no_show' => BookingStatus.noShow,
        _ => BookingStatus.unknown,
      };

  /// Still relevant to the customer ("Booking Kamu").
  bool get isActive =>
      this == BookingStatus.pending ||
      this == BookingStatus.confirmed ||
      this == BookingStatus.inProgress;

  /// Schedule may still be changed by the customer.
  bool get isReschedulable =>
      this == BookingStatus.pending || this == BookingStatus.confirmed;
}
