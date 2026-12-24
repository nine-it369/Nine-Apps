import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/app.dart';
import 'package:nine_apps/core/di/injection.dart';
import 'package:nine_apps/core/errors/failures.dart';
import 'package:nine_apps/core/network/api_client.dart';
import 'package:nine_apps/core/router/app_router.dart';
import 'package:nine_apps/core/router/route_names.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/core/usecase/usecase.dart';
import 'package:nine_apps/features/profile/data/datasources/customer_account_remote_datasource.dart';
import 'package:nine_apps/features/profile/data/datasources/profile_remote_datasource.dart';
import 'package:nine_apps/features/profile/data/models/customer_address_model.dart';
import 'package:nine_apps/features/profile/data/models/customer_order_summary_model.dart';
import 'package:nine_apps/features/profile/domain/entities/customer_account_entities.dart';
import 'package:nine_apps/features/profile/domain/repositories/i_customer_account_repository.dart';
import 'package:nine_apps/features/profile/presentation/blocs/address_form_cubit.dart';
import 'package:nine_apps/features/profile/presentation/blocs/profile_bloc.dart';
import 'package:nine_apps/features/profile/presentation/screens/add_address_screen.dart';
import 'package:nine_apps/features/profile/presentation/screens/e_warranty_screen.dart';
import 'package:nine_apps/features/profile/presentation/screens/family_screen.dart';

/// Records requests and answers with [reply].
class _Adapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  final Object? Function(RequestOptions request) reply;

  _Adapter(this.reply);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({'status': 'success', 'data': reply(options)}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

class _Account implements ICustomerAccountRepository {
  final parents = <(RegionLevel, int?)>[];
  AddressDraftEntity? saved;

  @override
  Future<Either<Failure, List<RegionEntity>>> getRegions(
    RegionLevel level, {
    int? parentId,
  }) async {
    parents.add((level, parentId));
    return Either.right([
      for (final n in [1, 2])
        RegionEntity(id: (level.index + 1) * 10 + n, name: '${level.name} $n'),
    ]);
  }

  @override
  Future<Either<Failure, void>> createAddress(AddressDraftEntity draft) async {
    saved = draft;
    return Either.right(null);
  }

  @override
  Future<Either<Failure, void>> setPrimaryAddress(int id) async => Either.right(null);
  @override
  Future<Either<Failure, void>> deleteAddress(int id) async => Either.right(null);
  @override
  Future<Either<Failure, List<KoinTransactionEntity>>> getKoinHistory() async =>
      Either.right(const []);
  @override
  Future<Either<Failure, void>> claimVoucher(String code) async => Either.right(null);
  @override
  Future<Either<Failure, void>> cancelOrder(String orderNumber) async => Either.right(null);
  @override
  Future<Either<Failure, void>> confirmOrderArrival(int orderId) async => Either.right(null);
}

void _phoneView(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() async {
    await sl.reset();
    await configureDependencies();
  });

  group('backend contract', () {
    ApiClient clientWith(_Adapter adapter) {
      final client = sl<ApiClient>();
      client.dio.httpClientAdapter = adapter;
      return client;
    }

    test('profile update and password change send the fields the backend reads', () async {
      final adapter = _Adapter(
        (request) => request.method == 'GET'
            ? {
                'user': {'id': 7, 'name': 'Budi', 'phone': '0812', 'email': 'b@nine.id'},
              }
            : null,
      );
      final remote = ProfileRemoteDataSourceImpl(clientWith(adapter));

      final user = await remote.updateProfile(name: 'Budi', email: 'b@nine.id');
      expect(user.id, 7);
      expect(adapter.requests.first.data, {'name': 'Budi', 'email': 'b@nine.id'});

      await remote.changePassword(newPassword: 'rahasia123');
      expect(adapter.requests.last.path, '/auth/password/change');
      expect(adapter.requests.last.data, {
        'new_password': 'rahasia123',
        'confirmation_new_password': 'rahasia123',
      });
    });

    test('coins spent at checkout are negative', () async {
      final adapter = _Adapter(
        (_) => [
          {'id': 1, 'action': 'spend_checkout', 'amount': 200, 'description': ''},
          {'id': 2, 'action': 'earn_purchase', 'amount': 50, 'description': 'Cashback INV-1'},
        ],
      );
      final client = clientWith(adapter);
      final rows = await CustomerAccountRemoteDataSource(
        garageClient: client,
        mallClient: client,
      ).getKoinHistory();
      expect(rows.map((row) => row.amount), [-200, 50]);
      expect(rows.first.description, 'Dipakai saat checkout');
    });

    test('addresses and orders read the Nine Mall payload', () {
      final address = CustomerAddressModel.fromJson(const {
        'id': 5,
        'label': 'Home',
        'recipientName': 'Budi',
        'recipientPhone': '0812',
        'fullAddress': 'Jl. Mawar 1',
        'wardName': 'Gambir',
        'subdistrictName': 'Gambir Kota',
        'regencyName': 'Jakarta Pusat',
        'provinceName': 'DKI Jakarta',
        'postalCode': '10110',
        'isPrimary': true,
      });
      expect(address.label, 'Rumah');
      expect(address.recipientName, 'Budi');
      expect(address.phone, '0812');
      expect(address.fullAddress, 'Jl. Mawar 1, Gambir, Gambir Kota');
      expect(address.city, 'Jakarta Pusat');
      expect(address.isPrimary, isTrue);

      final order = CustomerOrderSummaryModel.fromJson(const {
        'id': 1,
        'order_number': 'INV-1',
        'status': 'paid',
        'total_amount': 150000,
        'courier_name': 'J&T',
        'variant_items': [
          {'variant_name': 'Merah', 'parent_name': 'Foglamp', 'qty': 2},
          {'variant_name': 'Relay', 'qty': 1},
        ],
      });
      expect(order.itemName, 'Foglamp');
      expect(order.itemsCount, 3);
      expect(order.courier, 'J&T');
    });
  });

  test('choosing a region loads the next level and clears deeper choices', () async {
    final account = _Account();
    final cubit = AddressFormCubit(account);
    addTearDown(cubit.close);
    await cubit.start();
    for (final level in RegionLevel.values) {
      await cubit.select(level, cubit.state.options[level]!.first);
    }
    expect(cubit.state.hasFullRegion, isTrue);
    expect(account.parents, [
      (RegionLevel.province, null),
      (RegionLevel.regency, 11),
      (RegionLevel.subdistrict, 21),
      (RegionLevel.ward, 31),
    ]);

    await cubit.select(RegionLevel.regency, const RegionEntity(id: 22, name: 'regency 2'));
    expect(cubit.state.selected.keys, [RegionLevel.province, RegionLevel.regency]);
    expect(cubit.state.options.containsKey(RegionLevel.ward), isFalse);
  });

  testWidgets('address form asks for missing data, then saves', (tester) async {
    tester.view.physicalSize = const Size(400, 1500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final account = _Account();
    await tester.pumpWidget(
      BlocProvider.value(
        value: sl<ProfileBloc>(),
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider(
            create: (_) => AddressFormCubit(account)..start(),
            child: const AddAddressScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Simpan Alamat'));
    await tester.pumpAndSettle();
    expect(find.text('Isi alamat lengkap.'), findsOneWidget);
    expect(account.saved, isNull);

    Future<void> type(String hint, String text) => tester.enterText(
          find.ancestor(of: find.text(hint), matching: find.byType(TextField)).first,
          text,
        );
    await type('Nama lengkap penerima', 'Budi');
    await type('08xxxxxxxxxx', '08123456789');
    await type('5 angka', '10110');
    await type('Nama jalan, nomor rumah, RT/RW, patokan', 'Jl. Mawar 1');
    for (final (hint, option) in [
      ('Pilih provinsi', 'province 1'),
      ('Pilih kota / kabupaten', 'regency 1'),
      ('Pilih kecamatan', 'subdistrict 1'),
      ('Pilih kelurahan / desa', 'ward 1'),
    ]) {
      await tester.tap(find.text(hint));
      await tester.pumpAndSettle();
      await tester.tap(find.text(option));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Simpan Alamat'));
    await tester.pumpAndSettle();

    expect(account.saved?.wardId, 41);
    expect(account.saved?.postalCode, '10110');
    expect(account.saved?.label, 'Home');
    expect(tester.takeException(), isNull);
  });

  testWidgets('every account screen fits a 360px phone', (tester) async {
    _phoneView(tester);
    await tester.pumpWidget(const NineApp());
    await tester.pumpAndSettle();
    AppRouter.router.go(RouteNames.profile);
    await tester.pumpAndSettle();
    expect(find.text('Lingkaran Keluarga Pratama'), findsOneWidget);

    for (final (route, title) in [
      (RouteNames.family, 'Keluarga Saya'),
      (RouteNames.eWarranty, 'Paspor Servis & E-Warranty'),
      (RouteNames.vehicleHealth, 'Kesehatan & Odometer'),
      (RouteNames.invoices, 'e-Faktur & Invoice'),
      (RouteNames.loyalty, 'Nine VIP Pass & N-Coins'),
      (RouteNames.vouchers, 'Voucher & Kupon Saya'),
      (RouteNames.savedAddresses, 'Daftar Alamat'),
      (RouteNames.orderHistory, 'Riwayat Pesanan'),
      (RouteNames.editProfile, 'Edit Profil'),
      (RouteNames.changePassword, 'Ubah Password'),
    ]) {
      AppRouter.router.push<void>(route).ignore();
      await tester.pumpAndSettle();
      expect(find.text(title), findsWidgets, reason: route);
      expect(tester.takeException(), isNull, reason: route);
      AppRouter.router.pop();
      await tester.pumpAndSettle();
    }
    AppRouter.router.go(RouteNames.home);
    await tester.pumpAndSettle();
  });

  testWidgets('features without a backend say so instead of showing demo data', (tester) async {
    for (final screen in const [
      FamilyScreen(family: null),
      EWarrantyScreen(warranty: null),
    ]) {
      await tester.pumpWidget(MaterialApp(theme: AppTheme.lightTheme, home: screen));
      expect(find.text('Segera Hadir'), findsOneWidget);
      expect(find.text('Ratna Sari'), findsNothing);
    }
  });
}
