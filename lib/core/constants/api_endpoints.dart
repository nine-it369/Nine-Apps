class ApiEndpoints {
  ApiEndpoints._();

  // Garage Core Endpoints (Port 8080 /api/v1)
  static const String workshops = '/workshops';
  static const String services = '/services';
  static const String packages = '/packages';
  static const String variants = '/variants';
  static const String variantsSearch = '/variants/search';
  static const String catalogSellable = '/catalog/sellable';
  static const String regencies = '/regencies';
  static const String vouchers = '/vouchers';
  static const String validateVoucher = '/vouchers/validate';

  static const String bookings = '/bookings';
  static const String bookingAvailability = '/bookings/availability';
  static const String bookingPreview = '/bookings/preview';
  static const String bookingCancelPreview = '/bookings/cancel-preview';
  static const String bookingUpdates = '/bookings/updates';
  static const String customerBookings = '/customers/me/bookings';
  static String customerBookingDetail(String ticket) =>
      '/customers/me/bookings/${Uri.encodeComponent(ticket)}';
  static const String garageCategories = '/categories';
  static const String workOrders = '/workorders';

  // Mall Core Endpoints (Port 8081 /api/v1)
  static const String mallCarousels = '/carousels';
  static const String mallCategories = '/categories';
  static const String mallWarehouses = '/warehouses';
  static const String mallCart = '/cart';
  static const String mallCheckout = '/checkout';
  static const String mallOrders = '/orders';
  static const String mallPaymentStatus = '/payments/status';

  // Customer & Auth
  // Contract: D:/Garage Website/Backend/internal/shared/auth/handler/http/auth/route.go
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String sendOtp = '/auth/otp/send';
  static const String verifyRegistration = '/auth/register/verify';
  static const String passwordResetRequest = '/auth/password/reset-request';
  static const String passwordResetConfirm = '/auth/password/reset-confirm';
  static const String customerProfile = '/customers/me';
  static const String customerAddresses = '/customers/me/addresses';
  static const String customerVouchers = '/customers/me/vouchers';
  static const String customerVehicles = '/customers/me/vehicles';
}
