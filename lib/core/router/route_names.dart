class RouteNames {
  RouteNames._();

  static const String home = '/';
  static const String homeSearch = '/search';
  static const String driveClubLeaderboard = '/driveclub';
  static const String accessories = '/accessories';
  static const String mall = '/mall';
  static const String mallCategory = '/mall/category/:id';
  static const String mallProductDetail = '/mall/product/:id';
  static const String mallCart = '/mall/cart';
  static const String mallCheckout = '/mall/checkout';
  static const String mallPayment = '/mall/payment/:orderId';

  static String mallCategoryPath(int id) => '/mall/category/$id';
  static String mallProductDetailPath(int id) => '/mall/product/$id';
  static String mallPaymentPath(String orderId) =>
      '/mall/payment/${Uri.encodeComponent(orderId)}';
  static const String profile = '/profile';

  static const String garage = '/garage';
  static const String garageSpk = '/garage/spk';
  static const String booking = '/booking';
  static const String bookingSuccess = '/booking/success';
  static const String ticketLookup = '/tickets';

  static const String smartLampStudio = '/smart-lamp';
  static const String sensorOverride = '/smart-lamp/sensor-override';

  static const String iotGps = '/iot/gps';
  static const String iotGeofence = '/iot/gps/geofence';
  static const String iotGpsPlayback = '/iot/gps/playback';
  static const String iotDashcam = '/iot/dashcam';
  static const String iotPairing = '/iot/pairing';

  static const String editProfile = '/profile/edit';
  static const String changePassword = '/profile/password';
  static const String vouchers = '/profile/vouchers';
  static const String loyalty = '/profile/loyalty';
  static const String savedAddresses = '/profile/addresses';
  static const String orderHistory = '/profile/orders';
  static const String family = '/profile/family';
  static const String eWarranty = '/profile/warranty';
  static const String vehicleHealth = '/profile/health';
  static const String invoices = '/profile/invoices';
  static const String addAddress = '/profile/addresses/new';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String resetPasswordConfirm = '/reset-password-confirm';
}
