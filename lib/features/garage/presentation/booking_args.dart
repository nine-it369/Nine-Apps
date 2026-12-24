/// Optional starting point for the booking form, passed as route `extra`.
class BookingArgs {
  /// Existing booking to change.
  final String? ticket;

  /// Package or product to select in advance.
  final int? packageId;
  final int? variantId;

  const BookingArgs({this.ticket, this.packageId, this.variantId});
}
