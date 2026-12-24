import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/network/api_client.dart';
import 'package:nine_apps/core/utils/error_sanitizer.dart';
import 'package:nine_apps/features/garage/data/datasources/garage_remote_datasource.dart';
import 'package:nine_apps/features/garage/data/models/booking_model.dart';
import 'package:nine_apps/features/garage/data/models/variant_model.dart';
import 'package:nine_apps/features/garage/data/repositories/garage_repository_impl.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_variant_item_entity.dart';

class _GarageFakeBackend implements HttpClientAdapter {
  final Map<String, (int, Map<String, dynamic>)> routes = {};
  final Set<String> offline = {};
  final List<RequestOptions> requests = [];

  void on(String route, int status, [Map<String, dynamic> body = const {}]) =>
      routes[route] = (status, body);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final key = '${options.method} ${options.path}';
    requests.add(options);
    if (offline.contains(key)) {
      throw DioException.connectionError(
        requestOptions: options,
        reason: 'SocketException',
      );
    }
    final (status, body) = routes[key] ?? (404, {'message': 'not found'});
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('Garage Data Layer — VariantModel, BookingModel, RemoteDataSource & Repository', () {
    late _GarageFakeBackend backend;
    late GarageRemoteDataSourceImpl remote;
    late GarageRepositoryImpl repo;

    setUp(() {
      backend = _GarageFakeBackend();
      final api = ApiClient.create(customBaseUrl: 'http://garage.test/api/v1');
      api.dio.httpClientAdapter = backend;
      remote = GarageRemoteDataSourceImpl(api);
      repo = GarageRepositoryImpl(remote);
    });

    test('Booking detail shows the voucher amounts of the booking itself', () async {
      const items = {'booking_ticket': 'TGR-1', 'sub_total': 1104900, 'discount_amount': 0};
      backend
        ..on('GET /customers/me/bookings/TGR-1', 200, {
          'data': {...items, 'total_amount': 1104900},
        })
        ..on('GET /bookings/TGR-1', 200, {
          'data': {'sub_total': 1619700, 'discount_amount': 250000, 'total_amount': 854900},
        });

      final booking = await remote.getCustomerBookingDetail('TGR-1');

      expect(booking.subTotal, 1104900);
      expect(booking.discountAmount, 250000);
      expect(booking.totalAmount, 854900);
    });

    test('Booking detail keeps the history amounts when the booking cannot be read', () async {
      backend
        ..on('GET /customers/me/bookings/TGR-1', 200, {
          'data': {'booking_ticket': 'TGR-1', 'total_amount': 1104900},
        })
        ..offline.add('GET /bookings/TGR-1');

      expect((await remote.getCustomerBookingDetail('TGR-1')).totalAmount, 1104900);
    });

    test('VariantModel parses parent, children, images, and required services', () {
      final model = VariantModel.fromJson(const {
        'id': 101,
        'product_id': 10,
        'category_id': 13,
        'product_name': 'BiLED Matrix Pro',
        'name': 'BiLED 3.0 Inch',
        'subtitle': 'Garansi 2 Tahun',
        'sku': 'BLD-300',
        'price': 2000000,
        'disc_price': 1850000,
        'installation_price': 350000,
        'installation_price_promo': 250000,
        'estimated_minutes': 90,
        'required_technicians': 2,
        'is_active': true,
        'is_available': true,
        'stock': 8,
        'thumbnail_id': 'thumb-1',
        'images': [
          'img-1',
          {'directus_files_id': 'img-2'},
        ],
        'required_services': [
          {
            'service_id': 5,
            'service_name': 'Instalasi Relay Set',
            'service_price': 150000,
            'service_disc_price': 100000,
            'estimated_minutes': 30,
            'required_technicians': 1,
            'vehicle_type': 'car',
            'is_ev': false,
            'is_mandatory': true,
          },
        ],
        'children': [
          {
            'id': 102,
            'name': 'Shroud BMW Sport',
            'price': 250000,
            'disc_price': 0,
            'stock': 5,
            'parent_id': 101,
          },
        ],
      });

      expect(model.id, 101);
      expect(model.nowPrice, 1850000);
      expect(model.installationPricePromo, 250000);
      expect(model.isInStock, isTrue);
      expect(model.displayName, 'BiLED 3.0 Inch');
      expect(model.images.length, 2);
      expect(model.children.length, 1);
      expect(model.requiredServices.length, 1);
      expect(model.requiredServices.first.serviceDiscPrice, 100000);
      expect(model.props, isNotEmpty);
    });

    test('BookingModel serializes toJson and deserializes fromJson cleanly', () {
      const entity = BookingEntity(
        id: 55,
        bookingTicket: 'BK-2026-0055',
        customerName: 'Aditya Pratama',
        customerPhone: '628123456789',
        customerEmail: 'aditya@nine.id',
        custAddress: 'Jl. Widara Raya No. 38',
        cityId: 3173,
        cityName: 'Jakarta Barat',
        vehicleType: 'car',
        vehicleModel: 'Honda HR-V RS',
        vehiclePlat: 'B 1999 NNE',
        vehicleColor: 'Hitam',
        workshopId: 1,
        bookingDate: '2026-12-20',
        hour: '10:00',
        referralSource: 'instagram',
        serviceIds: [1, 2],
        packageIds: [3],
        variantItems: [BookingVariantItemEntity(variantId: 101, qty: 2)],
        voucherId: 4,
        voucherCode: 'NINE50',
        subTotal: 1500000,
        discountAmount: 50000,
        totalAmount: 1450000,
        status: 'PENDING',
        notes: 'Mohon cek aki juga',
      );

      final model = BookingModel.fromEntity(entity);
      final json = model.toCreateJson();
      expect(json['customer_name'], 'Aditya Pratama');
      expect(json['customer_phone'], '628123456789');
      expect(json['workshop_id'], 1);
      expect(json['service_items'], hasLength(2));
      expect(json['package_items'], hasLength(1));
      expect(json['variant_items'], hasLength(1));

      final parsed = BookingModel.fromJson(const {
        'id': 55,
        'booking_ticket': 'BK-2026-0055',
        'customer_name': 'Aditya Pratama',
        'customer_phone': '628123456789',
        'customer_email': 'aditya@nine.id',
        'cust_address': 'Jl. Widara Raya No. 38',
        'city_id': 3173,
        'vehicle_type': 'car',
        'vehicle_model': 'Honda HR-V RS',
        'vehicle_plat': 'B 1999 NNE',
        'vehicle_color': 'Hitam',
        'workshop_id': 1,
        'booking_date': '2026-12-20',
        'hour': '10:00',
        'referral_source': 'instagram',
        'sub_total': 1500000,
        'discount_amount': 50000,
        'total_amount': 1450000,
        'status': 'CONFIRMED',
      });
      expect(parsed.bookingTicket, 'BK-2026-0055');
      expect(parsed.status, 'CONFIRMED');
      expect(parsed.totalAmount, 1450000);
    });

    test('GarageRepositoryImpl calls all endpoints and sanitizes failures', () async {
      backend
        ..on('GET /workshops', 200, {
          'data': [
            {
              'id': 1,
              'name': 'Nine Garage Arcadia',
              'code': 'ARC',
              'address': 'Daan Mogot',
              'city': 'Tangerang',
            },
          ],
        })
        ..on('GET /services', 200, {
          'data': [
            {
              'id': 10,
              'name': 'Pasang BiLED',
              'short_desc': 'Instalasi rapi',
              'price': 450000,
              'now_price': 400000,
              'estimated_minutes': 90,
              'required_technicians': 1,
              'warranty_months': 12,
              'vehicle_type': 'car',
              'is_ev': false,
            },
          ],
        })
        ..on('GET /packages', 200, {
          'data': [
            {
              'id': 20,
              'name': 'Paket Retrofit Pro',
              'description': 'Paket komplit',
              'price': 2450000,
              'now_price': 2250000,
            },
          ],
        })
        ..on('GET /catalog/sellable', 200, {
          'data': [
            {
              'id': 101,
              'name': 'BiLED Matrix',
              'price': 1850000,
            },
          ],
        })
        ..on('GET /variants/search', 200, {
          'data': [
            {
              'id': 101,
              'name': 'BiLED Matrix',
              'price': 1850000,
            },
          ],
        })
        ..on('GET /variants', 200, {
          'data': [
            {
              'id': 101,
              'name': 'BiLED Matrix',
              'price': 1850000,
            },
          ],
        })
        ..on('GET /regencies', 200, {
          'data': [
            {'id': 3173, 'name': 'Jakarta Barat', 'province_name': 'DKI Jakarta'},
          ],
        })
        ..on('GET /bookings/availability', 200, {
          'data': [
            {
              'hour': '09:00',
              'remaining_capacity': 3,
              'status': 'available',
            },
          ],
        })
        ..on('POST /bookings/preview', 200, {'status': 'ok'})
        ..on('POST /bookings/cancel-preview', 200, {'status': 'ok'})
        ..on('GET /vouchers', 200, {
          'data': [
            {
              'id': 4,
              'code': 'NINE50',
              'name': 'Diskon 50rb',
              'discount_type': 'fixed',
              'discount_car': 50000,
              'discount_motorcycle': 50000,
            },
          ],
        })
        ..on('POST /vouchers/validate', 200, {
          'data': {
            'is_valid': true,
            'discount_amount': 50000,
            'message': 'Voucher valid',
          },
        })
        ..on('POST /bookings', 201, {
          'data': {
            'id': 99,
            'booking_ticket': 'BK-2026-0099',
            'customer_name': 'Aditya',
            'customer_phone': '628123456789',
            'cust_address': 'Jakarta',
            'city_id': 3173,
            'vehicle_type': 'car',
            'vehicle_model': 'Honda HR-V',
            'vehicle_plat': 'B 1999 NNE',
            'vehicle_color': 'Hitam',
            'workshop_id': 1,
            'booking_date': '2026-12-20',
            'hour': '09:00',
            'referral_source': 'instagram',
            'sub_total': 450000,
            'total_amount': 450000,
            'status': 'PENDING',
          },
        })
        ..on('PATCH /bookings/BK-2026-0099', 200, {
          'data': {
            'id': 99,
            'booking_ticket': 'BK-2026-0099',
            'customer_name': 'Aditya Updated',
            'customer_phone': '628123456789',
            'cust_address': 'Jakarta',
            'city_id': 3173,
            'vehicle_type': 'car',
            'vehicle_model': 'Honda HR-V',
            'vehicle_plat': 'B 1999 NNE',
            'vehicle_color': 'Hitam',
            'workshop_id': 1,
            'booking_date': '2026-12-20',
            'hour': '10:00',
            'referral_source': 'instagram',
            'sub_total': 450000,
            'total_amount': 450000,
            'status': 'CONFIRMED',
          },
        })
        ..on('GET /bookings/BK-2026-0099', 200, {
          'data': {
            'id': 99,
            'booking_ticket': 'BK-2026-0099',
            'customer_name': 'Aditya Updated',
            'customer_phone': '628123456789',
            'cust_address': 'Jakarta',
            'city_id': 3173,
            'vehicle_type': 'car',
            'vehicle_model': 'Honda HR-V',
            'vehicle_plat': 'B 1999 NNE',
            'vehicle_color': 'Hitam',
            'workshop_id': 1,
            'booking_date': '2026-12-20',
            'hour': '10:00',
            'referral_source': 'instagram',
            'sub_total': 450000,
            'total_amount': 450000,
            'status': 'CONFIRMED',
          },
        });

      expect((await repo.getWorkshops()).isRight, isTrue);
      expect((await repo.getServices(vehicleType: 'car')).isRight, isTrue);
      expect((await repo.getPackages()).isRight, isTrue);
      expect((await repo.getVariants(workshopId: 1, search: 'BiLED')).isRight, isTrue);
      expect((await repo.searchRegencies('Jakarta')).isRight, isTrue);
      expect(
        (await repo.getAvailability(workshopId: 1, bookingDate: '2026-12-20')).isRight,
        isTrue,
      );
      expect(
        (await repo.previewBooking(
          workshopId: 1,
          bookingDate: '2026-12-20',
          hour: '09:00',
          customerPhone: '628123456789',
          serviceIds: const [10],
          packageIds: const [],
          isEv: false,
        ))
            .isRight,
        isTrue,
      );
      expect(
        (await repo.cancelPreviewBooking(
          workshopId: 1,
          bookingDate: '2026-12-20',
          hour: '09:00',
          customerPhone: '628123456789',
        ))
            .isRight,
        isTrue,
      );
      expect((await repo.getAvailableVouchers(workshopId: 1)).isRight, isTrue);
      expect(
        (await repo.validateVoucher(
          voucherId: 4,
          vehicleType: 'car',
          bookingDate: '2026-12-20',
          hour: '09:00',
          isEv: false,
          workshopId: 1,
          serviceIds: const [10],
          packageIds: const [],
        ))
            .isRight,
        isTrue,
      );

      const booking = BookingEntity(
        customerName: 'Aditya',
        customerPhone: '628123456789',
        custAddress: 'Jakarta',
        cityId: 3173,
        vehicleType: 'car',
        vehicleModel: 'Honda HR-V',
        vehiclePlat: 'B 1999 NNE',
        vehicleColor: 'Hitam',
        workshopId: 1,
        bookingDate: '2026-12-20',
        hour: '09:00',
        referralSource: 'instagram',
        serviceIds: [10],
        subTotal: 450000,
        totalAmount: 450000,
      );
      expect((await repo.submitBooking(booking)).isRight, isTrue);
      expect((await repo.updateBooking('BK-2026-0099', booking)).isRight, isTrue);
      expect((await repo.getBookingByTicket('BK-2026-0099')).isRight, isTrue);

      // Error sanitization check
      backend.offline.add('GET /workshops');
      final failRes = await repo.getWorkshops();
      expect(failRes.isLeft, isTrue);
      final msg = failRes.fold((f) => f.message, (_) => '');
      expect(ErrorSanitizer.isTechnicalError(msg), isFalse);
    });
  });
}
