import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/errors/failures.dart';
import 'package:nine_apps/core/network/api_client.dart';
import 'package:nine_apps/core/network/interceptors/auth_interceptor.dart';
import 'package:nine_apps/core/usecase/usecase.dart';
import 'package:nine_apps/features/mall/data/datasources/mall_remote_datasource.dart';
import 'package:nine_apps/features/mall/data/models/mall_models.dart';
import 'package:nine_apps/features/mall/data/repositories/mall_repository_impl.dart';
import 'package:nine_apps/features/mall/domain/entities/mall_entities.dart';
import 'package:nine_apps/features/mall/domain/repositories/i_mall_repository.dart';
import 'package:nine_apps/features/mall/domain/usecases/mall_usecases.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_bloc.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_catalog_cubit.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_event.dart';

MallProductEntity _product(int id) => MallProductEntity(
      id: id,
      categoryId: 1,
      productName: 'P$id',
      name: 'P$id',
      subtitle: '',
      sku: 'S$id',
      price: 1000,
      discPrice: 900,
      stock: 5,
    );

const _child = MallProductVariantOptionEntity(
  id: 77,
  name: 'H11',
  sku: 'H11',
  price: 1200,
  discPrice: 1100,
  stock: 3,
);

class _NoRemote implements IMallRemoteDataSource {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Three pages of two products; [fail] makes the next request fail.
class _PagedRepo extends MallRepositoryImpl {
  bool fail = false;
  Duration delay = Duration.zero;
  final queries = <MallCatalogQuery>[];

  _PagedRepo() : super(_NoRemote());

  @override
  Future<Either<Failure, MallCatalogPage>> getVariants(MallCatalogQuery query) async {
    queries.add(query);
    final wait = delay;
    if (wait > Duration.zero) await Future<void>.delayed(wait);
    if (fail) return Either.left(const ServerFailure('Koneksi terputus.'));
    final first = query.page * 10;
    return Either.right(
      MallCatalogPage(
        items: [_product(first), _product(first + 1)],
        total: 6,
        hasMore: query.page < 3,
      ),
    );
  }
}

/// Account cart held in memory, as the backend would.
class _AccountCart implements IMallCartRepository {
  final log = <String>[];
  List<CartItemEntity> items = [];
  bool failAdd = false;

  @override
  Future<Either<Failure, List<CartItemEntity>>> getCart() async => Either.right(List.of(items));

  @override
  Future<Either<Failure, void>> addToCart(CartItemEntity item) async {
    log.add('add ${item.variantId} x${item.quantity}');
    if (failAdd) return Either.left(const ServerFailure('Stok tidak cukup.'));
    items.add(CartItemEntity(
      id: 500 + items.length,
      product: item.product,
      variant: item.variant,
      quantity: item.quantity,
      warehouseName: '',
    ));
    return Either.right(null);
  }

  @override
  Future<Either<Failure, void>> updateQuantity(int cartId, int quantity) async {
    log.add('qty $cartId=$quantity');
    items = [for (final i in items) i.id == cartId ? i.copyWith(quantity: quantity) : i];
    return Either.right(null);
  }

  @override
  Future<Either<Failure, void>> setChecked(int cartId, {required bool isChecked}) async {
    log.add('check $cartId=$isChecked');
    items = [for (final i in items) i.id == cartId ? i.copyWith(isSelected: isChecked) : i];
    return Either.right(null);
  }

  @override
  Future<Either<Failure, void>> remove(int cartId) async {
    log.add('remove $cartId');
    items = items.where((i) => i.id != cartId).toList();
    return Either.right(null);
  }
}

Future<void> _settle() => Future<void>.delayed(const Duration(milliseconds: 30));

void main() {
  group('MallCatalogCubit', () {
    test('loads pages in order, keeps items when a page fails, stops at the end', () async {
      final repo = _PagedRepo();
      final cubit = MallCatalogCubit(GetMallCatalogUseCase(repo));
      addTearDown(cubit.close);

      await cubit.load(const MallCatalogQuery(search: 'bi', limit: 2));
      expect(cubit.state.status, MallCatalogStatus.loaded);
      expect(cubit.state.total, 6);

      repo.fail = true;
      await cubit.loadMore();
      expect(cubit.state.items.length, 2);
      expect(cubit.state.errorMessage, 'Koneksi terputus.');

      repo.fail = false;
      await cubit.loadMore();
      await cubit.loadMore();
      expect(cubit.state.items.map((p) => p.id), [10, 11, 20, 21, 30, 31]);
      expect(cubit.state.hasMore, isFalse);
      final calls = repo.queries.length;
      await cubit.loadMore();
      expect(repo.queries.length, calls);
      expect(repo.queries.last.search, 'bi');
    });

    test('a slower older search never replaces the newer one', () async {
      final repo = _PagedRepo()..delay = const Duration(milliseconds: 40);
      final cubit = MallCatalogCubit(GetMallCatalogUseCase(repo));
      addTearDown(cubit.close);

      final older = cubit.load(const MallCatalogQuery(search: 'old'));
      repo.delay = Duration.zero;
      await cubit.load(const MallCatalogQuery(search: 'new', page: 2));
      await older;
      expect(cubit.state.query.search, 'new');
      expect(cubit.state.items.first.id, 20);
    });
  });

  group('Account cart', () {
    late _AccountCart cart;
    late MallBloc bloc;

    setUp(() {
      cart = _AccountCart();
      final repo = _PagedRepo();
      bloc = MallBloc(
        getMallHomeDataUseCase: GetMallHomeDataUseCase(repo),
        trackMallShipmentUseCase: TrackMallShipmentUseCase(repo),
        cartUseCases: MallCartUseCases(cart),
      );
    });
    tearDown(() => bloc.close());

    test('guest cart stays on the device, then moves to the account on sign-in', () async {
      bloc.add(AddToCartEvent(product: _product(1), variant: _child, quantity: 2));
      await _settle();
      expect(cart.log, isEmpty);
      expect(bloc.state.cartItems.single.id, isNegative);

      bloc.add(const MallSessionChangedEvent(isSignedIn: true));
      await _settle();
      expect(cart.log, ['add 77 x2']); // the chosen child, not its parent
      expect(bloc.state.cartItems.single.id, 500);

      bloc.add(const MallSessionChangedEvent(isSignedIn: false));
      await _settle();
      expect(bloc.state.cartItems, isEmpty);
      expect(cart.items, hasLength(1));
    });

    test('changes are sent in order; an order never deletes through the cart API', () async {
      bloc
        ..add(const MallSessionChangedEvent(isSignedIn: true))
        ..add(AddToCartEvent(product: _product(1)));
      await _settle();
      bloc
        ..add(const UpdateCartQuantityEvent(cartItemId: 500, delta: 2))
        ..add(const ToggleCartItemSelectionEvent(500));
      await _settle();
      expect(cart.log, ['add 1 x1', 'qty 500=3', 'check 500=false']);
      expect(bloc.state.cartItems.single.quantity, 3);

      cart.items = []; // the backend empties ordered lines itself
      bloc.add(const MallOrderPlacedEvent());
      await _settle();
      expect(bloc.state.cartItems, isEmpty);
      expect(cart.log.where((l) => l.startsWith('remove')), isEmpty);
    });

    test('a refused addition disappears again and tells why', () async {
      cart.failAdd = true;
      final messages = <String?>[];
      final sub = bloc.stream.listen((s) => messages.add(s.errorMessage));
      addTearDown(sub.cancel);
      bloc
        ..add(const MallSessionChangedEvent(isSignedIn: true))
        ..add(AddToCartEvent(product: _product(1)));
      await _settle();
      expect(bloc.state.cartItems, isEmpty);
      expect(messages, contains('Stok tidak cukup.'));
    });
  });

  group('Backend payloads', () {
    test('order uses the chosen child, package lines and the voucher code', () {
      final request = MallCheckoutRequest(
        items: [
          CartItemEntity(
            id: 1,
            product: _product(5),
            variant: _child,
            quantity: 2,
            warehouseName: '',
          ),
          CartItemEntity(
            id: 2,
            product: _product(9),
            quantity: 3,
            packageId: 9,
            packageItems: const [
              MallCartPackageItem(variantId: 20, childVariantId: 21, name: 'A', quantity: 2),
            ],
            warehouseName: '',
          ),
        ],
        addressId: 1,
        paymentMethodSlug: 'qris',
        vouchers: const [
          MallAppliedVoucher('HEMAT'),
          MallAppliedVoucher('ONGKIR', isShipping: true),
        ],
      );
      final order = MallRemoteDataSourceImpl.createOrderPayload(request);
      expect(order['voucher_code'], 'HEMAT');
      expect(order['shipping_voucher_code'], 'ONGKIR');
      expect(order['variant_items'], [
        {'variant_id': 77, 'qty': 2},
        {'variant_id': 21, 'qty': 6, 'package_id': 9, 'package_item_index': 0},
      ]);
      expect(order['package_items'], [
        {'package_id': 9, 'qty': 3},
      ]);
      final preview = MallRemoteDataSourceImpl.previewPayload(request);
      expect((preview['items'] as List).first, {'type': 'variant', 'id': 77, 'qty': 2});
    });

    test('variants are identified by variant_id, specs may arrive as JSON text', () {
      final product = MallProductModel.fromJson(const {
        'id': 3,
        'variant_id': 88,
        'name': 'BiLED',
        'original_price': 1000,
        'disc_price': 800,
        'specs': '{"Daya":"60W"}',
      });
      expect(product.id, 88);
      expect(product.price, 1000);
      expect(product.effectivePrice, 800);
      expect(product.specs['Daya'], '60W');
    });

    test('cart lines map to the child variant', () async {
      final dio = Dio(BaseOptions(baseUrl: 'http://mall.test/api/v1'))
        ..interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) => handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {
                  'data': [
                    {
                      'id': 41,
                      'variant_id': 77,
                      'parent_id': 5,
                      'item_name': 'Projector',
                      'variant_name': 'H11',
                      'original_price': 1200,
                      'price': 1100,
                      'qty': 2,
                      'available_stock': 3,
                      'is_checked': true,
                    },
                  ],
                },
              ),
            ),
          ),
        );
      final ds = MallRemoteDataSourceImpl(
        ApiClient(dio: dio, authInterceptor: AuthInterceptor()),
      );
      final line = (await ds.getCart()).single;
      expect(line.id, 41);
      expect(line.variantId, 77);
      expect(line.product.id, 5);
      expect(line.subtotal, 2200);
    });
  });
}
