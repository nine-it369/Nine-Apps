import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/errors/exceptions.dart';
import 'package:nine_apps/core/errors/failures.dart';
import 'package:nine_apps/core/network/api_client.dart';
import 'package:nine_apps/core/network/interceptors/auth_interceptor.dart';
import 'package:nine_apps/core/usecase/usecase.dart';
import 'package:nine_apps/features/mall/data/datasources/mall_payment_sse_datasource.dart';
import 'package:nine_apps/features/mall/data/datasources/mall_remote_datasource.dart';
import 'package:nine_apps/features/mall/data/models/mall_models.dart';
import 'package:nine_apps/features/mall/data/repositories/mall_repository_impl.dart';
import 'package:nine_apps/features/mall/domain/entities/mall_entities.dart';
import 'package:nine_apps/features/mall/domain/usecases/mall_usecases.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_bloc.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_event.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_state.dart';

/// Answers like the Go backend (`internal/shop`) and records every request.
class _Backend {
  final requests = <RequestOptions>[];
  final routes = <String, Object?>{};

  ApiClient client() {
    final dio = Dio(BaseOptions(baseUrl: 'http://mall.test/api/v1'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          final body = routes['${options.method} ${options.path}'];
          if (body == null) {
            return handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.badResponse,
                error: const ServerException(message: 'HTTP 404', statusCode: 404),
              ),
            );
          }
          return handler.resolve(Response(requestOptions: options, statusCode: 200, data: body));
        },
      ),
    );
    return ApiClient(dio: dio, authInterceptor: AuthInterceptor());
  }

  RequestOptions last(String path) => requests.lastWhere((r) => r.path == path);
}

/// Real HTTP server speaking `text/event-stream` like gin's `c.SSEvent`.
Future<HttpServer> _sseServer(
  FutureOr<void> Function(HttpRequest request) handle,
) async {
  final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
  server.listen(handle);
  return server;
}

ApiClient _clientFor(HttpServer server, {String? token}) {
  final auth = AuthInterceptor()..setToken(token);
  return ApiClient(
    dio: Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}/api/v1')),
    authInterceptor: auth,
  );
}

void main() {
  group('MallPaymentSseDataSourceImpl (real HTTP, gin SSE format)', () {
    test('streams connected, heartbeat and payment_update events with Bearer auth', () async {
      String? auth;
      String? path;
      final server = await _sseServer((req) async {
        auth = req.headers.value(HttpHeaders.authorizationHeader);
        path = req.uri.path;
        req.response.headers.contentType = ContentType('text', 'event-stream');
        req.response
          ..write('event:connected\ndata:{"orderNumber":"ORD-1"}\n\n')
          ..write('event:heartbeat\ndata:{"timestamp":1}\n\n')
          ..write('event:payment_update\ndata:{"orderNumber":"ORD-1","status":"pending"}\n\n')
          ..write('event:payment_update\ndata:not-json\n\n')
          ..write('event:payment_update\ndata:{"orderNumber":"ORD-1","status":"paid"}\n\n');
        await req.response.flush();
        await req.response.close();
      });
      addTearDown(() => server.close(force: true));

      final ds = MallPaymentSseDataSourceImpl(_clientFor(server, token: 'jwt-123'));
      final events = await ds.subscribePayment('ORD-1').take(4).toList();
      ds.unsubscribe();

      expect(auth, 'Bearer jwt-123');
      expect(path, '/api/v1/payments/ORD-1/stream');
      expect(events[0].isConnected, isTrue);
      expect(events[1].isHeartbeat, isTrue);
      expect(events[2].status, MallPaymentStatus.waiting);
      expect(events[3].status, MallPaymentStatus.paid);

      // Repository hides transport details and exposes domain statuses only.
      final server2 = await _sseServer((req) async {
        req.response
          ..write('event:connected\ndata:{}\n\n')
          ..write('event:payment_update\ndata:{"status":"settlement"}\n\n');
        await req.response.close();
      });
      addTearDown(() => server2.close(force: true));
      final repo = MallRepositoryImpl(
        _NoRemote(),
        paymentStream: MallPaymentSseDataSourceImpl(_clientFor(server2, token: 't')),
      );
      expect(await repo.watchPaymentStatus('ORD-2').first, MallPaymentStatus.paid);
      repo.stopWatchingPayment();
    });

    test('reports 401 and a missing session as stream errors (no silent waiting)', () async {
      final server = await _sseServer((req) async {
        req.response.statusCode = HttpStatus.unauthorized;
        await req.response.close();
      });
      addTearDown(() => server.close(force: true));

      final rejected = MallPaymentSseDataSourceImpl(_clientFor(server, token: 'expired'));
      await expectLater(
        rejected.subscribePayment('ORD-1'),
        emitsError(isA<ServerException>().having((e) => e.statusCode, 'status', 401)),
      );
      rejected.unsubscribe();

      final noToken = MallPaymentSseDataSourceImpl(_clientFor(server));
      await expectLater(noToken.subscribePayment('ORD-1'), emitsError(isA<ServerException>()));
      noToken.unsubscribe();

      final repo = MallRepositoryImpl(
        _NoRemote(),
        paymentStream: MallPaymentSseDataSourceImpl(_clientFor(server)),
      );
      await expectLater(repo.watchPaymentStatus('ORD-1'), emitsError(isA<Failure>()));
      repo.stopWatchingPayment();
    });
  });

  group('MallRemoteDataSourceImpl catalog contract', () {
    test('every catalog endpoint uses the backend path, query and payload shape', () async {
      final backend = _Backend()
        ..routes['GET /carousels'] = {
          'data': [
            {'batch_name': 'home', 'urls': 'https://cdn.test/a.png'},
          ],
        }
        ..routes['GET /categories/parents'] = {
          'data': [
            {'id': 1, 'parent_id': null, 'name': 'Headlight', 'slug': 'headlight'},
          ],
        }
        ..routes['GET /variants'] = {
          'data': {
            'items': [
              {'id': 5, 'category_id': 1, 'name': 'X', 'sku': 'X', 'price': 100, 'disc_price': 90},
            ],
          },
        }
        ..routes['GET /variants/5'] = {
          'data': {'id': 5, 'category_id': 1, 'name': 'X', 'sku': 'X', 'price': 100, 'disc_price': 90},
        }
        ..routes['GET /flash/items'] = {'data': []}
        ..routes['GET /videos'] = {
          'data': [
            {'id': 1, 'title': 'Install', 'description': 'd', 'thumbnail_url': 'p', 'url': 'https://cdn.test/v.mp4'},
          ],
        }
        ..routes['GET /vouchers'] = {
          'data': [
            {'code': 'P10', 'name': 'Promo', 'discount_type': 'percentage', 'discount_value': 10},
          ],
        }
        ..routes['GET /reviews/variant/biled%20pro'] = {
          'data': {
            'reviews': [
              {'id': 1, 'customer_name': 'Budi', 'rating': 4, 'review_text': 'Mantap', 'created_at': '2026-12-01'},
            ],
          },
        }
        ..routes['POST /shipments/tracking'] = {
          'data': {
            'awb': 'JT1',
            'orderid': 'ORD-1',
            'history': [
              {'date_time': '2026-12-10 09:00:00', 'city_name': 'JAKARTA', 'status': 'Manifes'},
              {'date_time': '2026-12-11 10:30:00', 'city_name': 'BANDUNG', 'status': 'Transit'},
            ],
          },
        };
      final ds = MallRemoteDataSourceImpl(backend.client());

      expect((await ds.getCarousels()).single.imageUrl, 'https://cdn.test/a.png');
      expect(backend.last('/carousels').queryParameters, {'type': 'home'});
      expect((await ds.getCategories()).single.slug, 'headlight');

      final variants = await ds.getVariants(
        const MallCatalogQuery(categoryIds: [1, 4], search: 'bi', warehouseId: 2, limit: 5, page: 2),
      );
      expect(variants.items.single.id, 5);
      expect(backend.last('/variants').queryParameters, containsPair('warehouse_id', 2));
      expect(backend.last('/variants').queryParameters, containsPair('category_ids', '1,4'));

      expect((await ds.getVariantDetail(5, warehouseId: 2)).sku, 'X');
      expect(await ds.getFlashSaleVariants(warehouseId: 2), isEmpty);
      expect(backend.last('/flash/items').queryParameters['type'], 'variant');
      expect((await ds.getVideos()).single.videoUrl, 'https://cdn.test/v.mp4');
      expect((await ds.getVouchers()).single.discountLabel, '10%');

      final reviews = await ds.getVariantReviews('biled pro');
      expect(reviews.single.authorName, 'Budi');
      expect(reviews.single.createdAt, isNotNull);

      final tracking = await ds.trackShipment('  JT1 ');
      expect(backend.last('/shipments/tracking').data, {'awb': 'JT1', 'courier': 'jnt'});
      expect(tracking.status, 'Transit');
      expect(tracking.lastLocation, 'BANDUNG');
      expect(tracking.updatedAt, DateTime(2026, 12, 11, 10, 30));
      await ds.trackShipment('ORD-1');
      expect(backend.last('/shipments/tracking').data, {'orderNumber': 'ORD-1'});

      backend.routes.clear();
      await expectLater(ds.getCarousels(), throwsA(isA<DioException>()));
    });

    test('payment page is only accepted from Midtrans over https', () {
      Uri? page(String url) => MallPaymentSessionModel.fromJson({
            'orderNumber': 'ORD-1',
            'grossAmount': '1000',
            'paymentType': 'snap',
            'redirectUrl': url,
          }).paymentPage;
      expect(page('https://app.midtrans.com/snap/v4/redirection/x'), isNotNull);
      expect(page('http://app.midtrans.com/x'), isNull);
      expect(page('https://midtrans.com.evil.test/x'), isNull);
      expect(page('https://evilmidtrans.com/x'), isNull);
    });

    test('a refused voucher keeps its reason', () {
      final preview = MallOrderPreviewModel.fromJson({
        'subtotal': 10,
        'grand_total': 10,
        'vouchers': {
          'product': {'code': 'X', 'is_valid': false, 'message': 'Kode voucher tidak ditemukan'},
          'shipping': {'code': 'Y', 'is_valid': true, 'message': 'ok'},
        },
      });
      expect(preview.issueOf(const MallAppliedVoucher('X')), 'Kode voucher tidak ditemukan');
      expect(preview.issueOf(const MallAppliedVoucher('Y', isShipping: true)), isNull);
    });

    test('voucher, video, warehouse and shipping DTO variants', () {
      expect(
        MallVoucherModel.fromJson(const {'code': 'A', 'discount_type': 'fixed', 'discount_value': 25000}).discountLabel,
        '25Rb',
      );
      expect(
        MallVoucherModel.fromJson(const {'code': 'B', 'discount_type': 'fixed', 'discount_value': 500}).discountLabel,
        'Rp500',
      );
      expect(
        MallVoucherModel.fromJson(const {'code': 'C', 'targetType': 'shipping', 'discount_value': 1}).badgeLabel,
        'ONGKIR',
      );
      expect(MallVideoModel.fromJson(const {'poster_url': 'assets/p.webp', 'video_url': 'v'}).posterUrl, 'assets/p.webp');
      expect(MallWarehouseModel.fromJson(const {'id': 2, 'name': 'Gudang B'}).name, 'Gudang B');
      final unavailable = MallShippingOptionModel.fromJson(const {
        'courier_code': 'jne',
        'service_type': 'REG',
        'cost': 10000,
        'status': 'UNAVAILABLE',
      });
      expect(unavailable.isAvailable, isFalse);
      expect(unavailable.courierName, 'jne');
      expect(
        MallPaymentMethodModel.fromJson(const {'slug': 'qris', 'name': 'QRIS', 'category': 'qris'}).isQris,
        isTrue,
      );
    });
  });

  group('MallBloc catalog & cart actions', () {
    late _CatalogRepo repo;
    late MallBloc bloc;

    setUp(() {
      repo = _CatalogRepo();
      bloc = MallBloc(
        getMallHomeDataUseCase: GetMallHomeDataUseCase(repo),
        trackMallShipmentUseCase: TrackMallShipmentUseCase(repo),
      );
    });
    tearDown(() => bloc.close());

    test('catalog, warehouse switch and every cart action', () async {
      bloc.add(const InitMallEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.selectedWarehouse?.id, 1);

      expect(bloc.state.products.map((p) => p.id), [1, 2]);

      bloc
        ..add(const AddToCartEvent(product: _p1))
        ..add(const AddToCartEvent(product: _p1, quantity: 2))
        ..add(const AddToCartEvent(product: _p2));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.cartItems.length, 2);
      expect(bloc.state.cartItems.first.quantity, 3);

      final first = bloc.state.cartItems.first.id;
      bloc
        ..add(UpdateCartQuantityEvent(cartItemId: first, delta: -1))
        ..add(const ToggleAllCartSelectionEvent(false));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.cartItems.first.quantity, 2);
      expect(bloc.state.cartSelectedCount, 0);

      bloc
        ..add(ToggleCartItemSelectionEvent(first))
        ..add(const RemoveSelectedCartItemsEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.cartItems.map((i) => i.product.id), [2]);

      bloc.add(const SelectMallWarehouseEvent(_wh2));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.selectedWarehouse?.id, 2);
      expect(bloc.state.cartItems.single.warehouseName, 'Gudang Jakarta');
      expect(repo.lastWarehouseId, 2);

      bloc
        ..add(RemoveCartItemEvent(bloc.state.cartItems.single.id))
        ..add(const AddToCartEvent(product: _p1))
        ..add(const ClearCartEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.cartItems, isEmpty);
    });

    test('tracking validates input and surfaces friendly failures', () async {
      bloc.add(const TrackMallShipmentEvent('   '));
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(bloc.state.trackingError, isNotNull);

      repo.failTracking = true;
      bloc.add(const TrackMallShipmentEvent('JT404'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.trackingError, 'Nomor resi tidak ditemukan.');

      repo.failProducts = true;
      bloc.add(const InitMallEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.status, MallStatus.error);
    });

    test('events expose value equality', () {
      expect(const ToggleMallCartKoinEvent(true), const ToggleMallCartKoinEvent(true));
      expect(const UpdateCartQuantityEvent(cartItemId: 1, delta: 1).props, [1, 1]);
      expect(const ToggleAllCartSelectionEvent(true).props, [true]);
      expect(const RemoveCartItemEvent(3).props, [3]);
      expect(const ToggleCartItemSelectionEvent(4).props, [4]);
      expect(const SelectMallWarehouseEvent(_wh2).props, [_wh2]);
      expect(const InitMallEvent(warehouseId: 2).props, [2]);
      expect(const TrackMallShipmentEvent('X').props, ['X']);
      expect(const AddToCartEvent(product: _p1).props, isNotEmpty);
    });
  });
}

const _wh1 = MallWarehouseEntity(id: 1, name: 'Gudang Surabaya');
const _wh2 = MallWarehouseEntity(id: 2, name: 'Gudang Jakarta');
const _p1 = MallProductEntity(
  id: 1,
  categoryId: 1,
  productName: 'LUXIMOS',
  name: 'BiLED X',
  subtitle: '',
  sku: 'B1',
  price: 1000,
  discPrice: 900,
);
const _p2 = MallProductEntity(
  id: 2,
  categoryId: 2,
  productName: 'NINE',
  name: 'Foglamp',
  subtitle: '',
  sku: 'F1',
  price: 500,
  discPrice: 500,
);

class _NoRemote implements IMallRemoteDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

class _CatalogRepo extends MallRepositoryImpl {
  bool failProducts = false;
  bool failTracking = false;
  int? lastWarehouseId;

  _CatalogRepo() : super(_NoRemote());

  @override
  Future<Either<Failure, List<MallCarouselEntity>>> getCarousels() async => Either.right(const []);
  @override
  Future<Either<Failure, List<MallCategoryEntity>>> getCategories() async => Either.right(const []);
  @override
  Future<Either<Failure, List<MallWarehouseEntity>>> getWarehouses() async =>
      Either.right(const [_wh1, _wh2]);
  @override
  Future<Either<Failure, MallCatalogPage>> getVariants(MallCatalogQuery query) async {
    lastWarehouseId = query.warehouseId;
    if (failProducts) return Either.left(const ServerFailure('Katalog belum tersedia.'));
    return Either.right(const MallCatalogPage(items: [_p1, _p2], total: 2));
  }

  @override
  Future<Either<Failure, List<MallHighlightEntity>>> getHighlights() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, List<MallProductEntity>>> getFlashSaleVariants({
    int? warehouseId,
    int limit = 8,
  }) async =>
      Either.right(const []);
  @override
  Future<Either<Failure, List<MallVideoEntity>>> getVideos() async => Either.right(const []);
  @override
  Future<Either<Failure, List<MallVoucherEntity>>> getVouchers() async => Either.right(const []);
  @override
  Future<Either<Failure, MallShipmentTrackingEntity>> trackShipment(String awb) async => failTracking
      ? Either.left(const ServerFailure('Nomor resi tidak ditemukan.'))
      : Either.right(
          MallShipmentTrackingEntity(awbNumber: awb, courier: 'J&T', status: 'OK', lastLocation: '-'),
        );
}
