import 'dart:math' as math;

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/booking_addon_item_entity.dart';
import '../../domain/entities/booking_variant_item_entity.dart';
import '../models/booking_availability_model.dart';
import '../models/booking_model.dart';
import '../models/garage_category_model.dart';
import '../models/package_model.dart';
import '../models/regency_model.dart';
import '../models/service_model.dart';
import '../models/variant_model.dart';
import '../models/voucher_model.dart';
import '../models/workshop_model.dart';

abstract class IGarageRemoteDataSource {
  Future<List<WorkshopModel>> getWorkshops();
  Future<List<ServiceModel>> getServices({String? vehicleType});
  Future<List<PackageModel>> getPackages({
    String? vehicleType,
    bool? isEv,
    int? workshopId,
    int? maxPages,
  });
  Future<List<VariantModel>> getVariants({
    int? workshopId,
    int? categoryId,
    String? search,
    String? vehicleType,
    bool? isEv,
    int? page,
    int? limit,
  });
  Future<List<RegencyModel>> searchRegencies(String query);
  Future<List<BookingAvailabilityModel>> getAvailability({
    required int workshopId,
    required String bookingDate,
    String? endDate,
    String? excludeTicket,
  });
  Future<void> previewBooking({
    required int workshopId,
    required String bookingDate,
    required String hour,
    required String customerPhone,
    String? customerEmail,
    required List<int> serviceIds,
    required List<int> packageIds,
    List<BookingVariantItemEntity> variantItems = const [],
    List<BookingAddonItemEntity> addonItems = const [],
    required bool isEv,
  });
  Future<void> cancelPreviewBooking({
    required int workshopId,
    required String bookingDate,
    required String hour,
    required String customerPhone,
    String? customerEmail,
  });
  Future<List<VoucherModel>> getAvailableVouchers({
    int? workshopId,
    String? date,
    String? time,
  });
  Future<VoucherModel> claimVoucher(String code);
  Future<VoucherValidationResultModel> validateVoucher({
    required int voucherId,
    required String vehicleType,
    required String bookingDate,
    required String hour,
    required bool isEv,
    required int workshopId,
    required List<int> serviceIds,
    required List<int> packageIds,
    List<BookingVariantItemEntity> variantItems = const [],
    List<BookingAddonItemEntity> addonItems = const [],
  });
  Future<BookingModel> submitBooking(BookingModel booking);
  Future<BookingModel> updateBooking(String ticket, BookingModel booking);
  Future<BookingModel> getBookingByTicket(String ticket);
  Future<BookingHistoryPageModel> getCustomerBookings({int page = 1});
  Future<BookingModel> getCustomerBookingDetail(String ticket);
  Future<List<GarageCategoryModel>> getCategories();
}

class GarageRemoteDataSourceImpl implements IGarageRemoteDataSource {
  final ApiClient apiClient;

  GarageRemoteDataSourceImpl(this.apiClient);

  @override
  Future<List<WorkshopModel>> getWorkshops() async {
    final response = await apiClient.get(ApiEndpoints.workshops);
    if (response.statusCode == 200 && response.data != null) {
      final rawData = response.data['data'] as List<dynamic>? ?? [];
      return rawData
          .map((e) => WorkshopModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw const ServerException(message: 'Gagal memuat daftar cabang bengkel.');
  }

  @override
  Future<List<ServiceModel>> getServices({String? vehicleType}) => _getAllPages(
        ApiEndpoints.services,
        query: {'vehicle_type': ?_vehicleFilter(vehicleType)},
        fromJson: ServiceModel.fromJson,
        errorMessage: 'Gagal memuat katalog jasa servis.',
      );

  static String? _vehicleFilter(String? vehicleType) =>
      vehicleType == null || vehicleType.isEmpty || vehicleType == 'all' ? null : vehicleType;

  /// `/services` and `/packages` ignore `limit` and always answer 5 rows per page,
  /// so the whole catalog has to be read page by page.
  Future<List<T>> _getAllPages<T>(
    String endpoint, {
    required Map<String, dynamic> query,
    required T Function(Map<String, dynamic>) fromJson,
    required String errorMessage,
    int? maxPages,
  }) async {
    const parallelRequests = 4;

    Future<({List<T> items, int totalPages})> load(int page) async {
      final response = await apiClient.get<Map<String, dynamic>>(
        endpoint,
        queryParameters: {...query, 'page': page},
      );
      final body = response.data;
      if (response.statusCode != 200 || body == null) {
        throw ServerException(message: errorMessage);
      }
      final data = body['data'];
      final meta = body['meta'];
      return (
        items: [
          if (data is List)
            for (final e in data.whereType<Map<String, dynamic>>()) fromJson(e),
        ],
        totalPages:
            meta is Map ? int.tryParse(meta['total_page']?.toString() ?? '') ?? 1 : 1,
      );
    }

    final first = await load(1);
    final lastPage =
        maxPages == null ? first.totalPages : math.min(maxPages, first.totalPages);
    final result = [...first.items];
    for (var start = 2; start <= lastPage; start += parallelRequests) {
      final end = math.min(start + parallelRequests - 1, lastPage);
      final pages = await Future.wait([for (var p = start; p <= end; p++) load(p)]);
      for (final page in pages) {
        result.addAll(page.items);
      }
    }
    return result;
  }

  @override
  Future<List<PackageModel>> getPackages({
    String? vehicleType,
    bool? isEv,
    int? workshopId,
    int? maxPages,
  }) =>
      _getAllPages(
        ApiEndpoints.packages,
        query: {
          'vehicle_type': ?_vehicleFilter(vehicleType),
          'is_ev': ?isEv,
          'workshop_id': ?workshopId,
        },
        fromJson: PackageModel.fromJson,
        errorMessage: 'Gagal memuat katalog paket layanan.',
        maxPages: maxPages,
      );

  @override
  Future<List<VariantModel>> getVariants({
    int? workshopId,
    int? categoryId,
    String? search,
    String? vehicleType,
    bool? isEv,
    int? page,
    int? limit,
  }) async {
    final queryParams = <String, dynamic>{
      'limit': limit ?? 50,
      'page': ?page,
      'workshop_id': ?workshopId,
      'category_id': ?categoryId,
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (vehicleType != null && vehicleType.isNotEmpty && vehicleType != 'all')
        'vehicle_type': vehicleType,
      'is_ev': ?isEv,
    };
    final endpoint = (search != null && search.trim().isNotEmpty)
        ? ApiEndpoints.variantsSearch
        : ApiEndpoints.variants;
    final response = await apiClient.get(
      endpoint,
      queryParameters: queryParams,
    );
    if (response.statusCode == 200 && response.data != null) {
      final rawData = response.data['data'] as List<dynamic>? ?? [];
      return rawData
          .map((e) => VariantModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw const ServerException(message: 'Gagal memuat katalog produk suku cadang.');
  }

  @override
  Future<List<RegencyModel>> searchRegencies(String query) async {
    final response = await apiClient.get(
      ApiEndpoints.regencies,
      queryParameters: {
        if (query.trim().isNotEmpty) 'search': query.trim(),
      },
    );
    if (response.statusCode == 200 && response.data != null) {
      final rawData = response.data['data'] as List<dynamic>? ?? [];
      return rawData
          .map((e) => RegencyModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    throw const ServerException(message: 'Gagal memuat daftar kota/kabupaten.');
  }

  @override
  Future<List<BookingAvailabilityModel>> getAvailability({
    required int workshopId,
    required String bookingDate,
    String? endDate,
    String? excludeTicket,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.bookingAvailability,
      queryParameters: {
        'workshop_id': workshopId,
        if (endDate == null) 'booking_date': bookingDate else ...{
          'start_date': bookingDate,
          'end_date': endDate,
        },
        if (excludeTicket != null && excludeTicket.isNotEmpty)
          'exclude_ticket': excludeTicket,
      },
    );
    if (response.statusCode == 200 && response.data != null) {
      final rawData = response.data['data'];
      if (rawData is List) {
        return rawData
            .map((e) => BookingAvailabilityModel.fromJson(e as Map<String, dynamic>))
            .toList();
      }
      // Range answer: one list per date, null on days the branch is closed.
      if (rawData is Map) {
        return [
          for (final MapEntry(key: date, value: slots) in rawData.entries)
            if (slots is List)
              for (final slot in slots.whereType<Map<String, dynamic>>())
                BookingAvailabilityModel.fromJson(slot, date: date.toString()),
        ];
      }
    }
    return const [];
  }

  @override
  Future<void> previewBooking({
    required int workshopId,
    required String bookingDate,
    required String hour,
    required String customerPhone,
    String? customerEmail,
    required List<int> serviceIds,
    required List<int> packageIds,
    List<BookingVariantItemEntity> variantItems = const [],
    List<BookingAddonItemEntity> addonItems = const [],
    required bool isEv,
  }) async {
    final payload = {
      'workshop_id': workshopId,
      'booking_date': bookingDate,
      'hour': hour,
      if (customerPhone.trim().isNotEmpty) 'customer_phone': customerPhone.trim(),
      if (customerEmail != null && customerEmail.trim().isNotEmpty)
        'customer_email': customerEmail.trim(),
      ...bookingItemsJson(
        serviceIds: serviceIds,
        packageIds: packageIds,
        variantItems: variantItems,
        addonItems: addonItems,
      ),
      'is_ev': isEv,
    };

    await apiClient.post(ApiEndpoints.bookingPreview, data: payload);
  }

  @override
  Future<void> cancelPreviewBooking({
    required int workshopId,
    required String bookingDate,
    required String hour,
    required String customerPhone,
    String? customerEmail,
  }) async {
    final payload = {
      'workshop_id': workshopId,
      'booking_date': bookingDate,
      'hour': hour,
      if (customerPhone.trim().isNotEmpty) 'customer_phone': customerPhone.trim(),
      if (customerEmail != null && customerEmail.trim().isNotEmpty)
        'customer_email': customerEmail.trim(),
    };

    await apiClient.post(ApiEndpoints.bookingCancelPreview, data: payload);
  }

  @override
  Future<List<VoucherModel>> getAvailableVouchers({
    int? workshopId,
    String? date,
    String? time,
  }) async {
    final response = await apiClient.get(
      ApiEndpoints.vouchers,
      queryParameters: {
        'workshop_id': ?workshopId,
        'date': ?date,
        'time': ?time,
      },
    );
    if (response.statusCode == 200 && response.data != null) {
      final rawData = response.data['data'] as List<dynamic>? ?? [];
      return rawData
          .map((e) => VoucherModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    return const [];
  }

  @override
  Future<VoucherModel> claimVoucher(String code) async {
    final response = await apiClient.post<Map<String, dynamic>>(
      ApiEndpoints.claimVoucher,
      data: {'code': code},
    );
    final data = response.data?['data'];
    if (data is Map<String, dynamic>) return VoucherModel.fromJson(data);
    throw const ServerException(message: 'Gagal mengklaim voucher.');
  }

  @override
  Future<VoucherValidationResultModel> validateVoucher({
    required int voucherId,
    required String vehicleType,
    required String bookingDate,
    required String hour,
    required bool isEv,
    required int workshopId,
    required List<int> serviceIds,
    required List<int> packageIds,
    List<BookingVariantItemEntity> variantItems = const [],
    List<BookingAddonItemEntity> addonItems = const [],
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.validateVoucher,
      data: {
        'voucher_id': voucherId,
        'vehicle_type': vehicleType,
        'booking_date': bookingDate,
        'hour': hour,
        'is_ev': isEv,
        'workshop_id': workshopId,
        ...bookingItemsJson(
          serviceIds: serviceIds,
          packageIds: packageIds,
          variantItems: variantItems,
          addonItems: addonItems,
        ),
      },
    );
    if (response.statusCode == 200 && response.data != null) {
      final data = response.data['data'] as Map<String, dynamic>? ?? {};
      return VoucherValidationResultModel.fromJson(data);
    }
    throw const ServerException(message: 'Gagal memvalidasi kode voucher.');
  }

  @override
  Future<BookingModel> submitBooking(BookingModel booking) async {
    final response = await apiClient.post(
      ApiEndpoints.bookings,
      data: booking.toCreateJson(),
    );
    if ((response.statusCode == 200 || response.statusCode == 201) &&
        response.data != null) {
      final data = response.data['data'] as Map<String, dynamic>? ??
          response.data as Map<String, dynamic>;
      return BookingModel.fromJson(data);
    }
    throw const ServerException(message: 'Gagal membuat reservasi booking.');
  }

  @override
  Future<BookingModel> updateBooking(String ticket, BookingModel booking) async {
    final response = await apiClient.patch(
      '${ApiEndpoints.bookings}/$ticket',
      data: booking.toCreateJson(),
    );
    if (response.statusCode == 200 && response.data != null) {
      final data = response.data['data'] as Map<String, dynamic>? ??
          response.data as Map<String, dynamic>;
      return BookingModel.fromJson(data);
    }
    throw const ServerException(message: 'Gagal memperbarui reservasi booking.');
  }

  @override
  Future<BookingModel> getBookingByTicket(String ticket) async {
    final response = await apiClient.get('${ApiEndpoints.bookings}/$ticket');
    if (response.statusCode == 200 && response.data != null) {
      final data = response.data['data'] as Map<String, dynamic>;
      return BookingModel.fromJson(data);
    }
    throw const ServerException(message: 'Tiket reservasi tidak ditemukan.');
  }

  /// Backend returns `response.Paginated`: `{data: [...], meta: {page, total_page}}`
  /// with a fixed page size, so only `page` is sent.
  @override
  Future<BookingHistoryPageModel> getCustomerBookings({int page = 1}) async {
    final response = await apiClient.get<Map<String, dynamic>>(
      ApiEndpoints.customerBookings,
      queryParameters: {'page': page},
    );
    final body = response.data;
    if (response.statusCode == 200 && body != null) {
      return BookingHistoryPageModel.fromJson(body);
    }
    throw const ServerException(message: 'Gagal memuat riwayat booking & SPK.');
  }

  @override
  Future<BookingModel> getCustomerBookingDetail(String ticket) async {
    final (response, bill) = await (
      apiClient.get<Map<String, dynamic>>(ApiEndpoints.customerBookingDetail(ticket)),
      _bookingBill(ticket),
    ).wait;
    final data = response.data?['data'];
    if (response.statusCode == 200 && data is Map<String, dynamic>) {
      return BookingModel.fromJson({...data, ...bill});
    }
    throw const ServerException(message: 'Detail reservasi tidak ditemukan.');
  }

  /// The history endpoint leaves the voucher out of its amounts; the booking itself
  /// has what the customer really pays. Without it the history amounts stay.
  Future<Map<String, dynamic>> _bookingBill(String ticket) async {
    try {
      final response = await apiClient.get<Map<String, dynamic>>(
        '${ApiEndpoints.bookings}/${Uri.encodeComponent(ticket)}',
      );
      final data = response.data?['data'];
      if (data is! Map<String, dynamic> || data['total_amount'] == null) return const {};
      return {
        'total_amount': data['total_amount'],
        'discount_amount': data['discount_amount'],
      };
    } on Exception {
      return const {};
    }
  }

  @override
  Future<List<GarageCategoryModel>> getCategories() async {
    final response = await apiClient.get<Map<String, dynamic>>(ApiEndpoints.garageCategories);
    final data = response.data?['data'];
    if (response.statusCode == 200 && data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(GarageCategoryModel.fromJson)
          .where((c) => c.id > 0 && c.name.isNotEmpty)
          .toList();
    }
    throw const ServerException(message: 'Gagal memuat kategori produk bengkel.');
  }
}
