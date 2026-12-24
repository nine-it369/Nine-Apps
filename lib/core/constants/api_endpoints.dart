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
  static const String workOrders = '/work-orders';

  // Mall Core Endpoints (Port 8081 /api/v1)
  // Contract: D:/Frontend-Mall/app/services/*
  static const String mallCarousels = '/carousels';
  static const String mallCategories = '/categories/parents';
  static const String mallHighlights = '/highlights';
  static const String mallWarehouses = '/address/warehouses';
  static const String mallFlashItems = '/flash/items';
  static const String mallVideos = '/videos';
  static const String mallVouchers = '/vouchers';
  static const String mallCarts = '/carts';
  static const String mallActiveCart = '/carts/active';
  static const String mallOrders = '/orders';
  static const String mallCreatePayment = '/payments/create';
  static const String mallOrderPreview = '/orders/preview';
  static const String mallPaymentMethods = '/payment-methods';
  static const String mallShipmentTracking = '/shipments/tracking';

  static String mallCancelOrder(String orderNumber) =>
      '/orders/cancel/${Uri.encodeComponent(orderNumber)}';
  static String mallConfirmOrder(int id) => '/orders/$id/confirm';
  static String mallCartItem(int id) => '/carts/$id';
  static String mallCartToggle(int id) => '/carts/$id/toggle';
  static String mallVariantDetail(int id) => '/variants/$id';
  static String mallVariantStocks(String slug) =>
      '/stocks/variant/${Uri.encodeComponent(slug)}';
  static String mallVariantReviews(String slug) =>
      '/reviews/variant/${Uri.encodeComponent(slug)}';
  static String mallPaymentByOrder(String orderNumber) =>
      '/payments/${Uri.encodeComponent(orderNumber)}';
  static String mallPaymentStream(String orderNumber) =>
      '/payments/${Uri.encodeComponent(orderNumber)}/stream';

  // Customer & Auth
  // Contract: D:/Garage Website/Backend/internal/shared/auth/handler/http/auth/route.go
  static const String login = '/auth/login';
  static const String register = '/auth/register';
  static const String verificationStatus = '/user/verification-status';
  static const String verifyRegistration = '/auth/register/verify';
  static const String passwordResetRequest = '/auth/password/reset-request';
  static const String passwordResetConfirm = '/auth/password/reset-confirm';
  static const String passwordChange = '/auth/password/change';
  static const String customerProfile = '/customers/me';
  static const String mallAddresses = '/addresses';
  static const String mallKoinHistory = '/profile/koin/history';
  static const String claimVoucher = '/vouchers/claim';
  static const String customerAddresses = '/customers/me/addresses';
  static const String customerVouchers = '/customers/me/vouchers';
  static const String customerVehicles = '/customers/me/vehicles';
}
