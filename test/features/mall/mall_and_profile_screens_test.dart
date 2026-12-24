import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/di/injection.dart';
import 'package:nine_apps/core/errors/failures.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/core/usecase/usecase.dart';
import 'package:nine_apps/features/auth/domain/entities/user_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/voucher_entity.dart';
import 'package:nine_apps/features/garage/presentation/screens/ticket_lookup_screen.dart';
import 'package:nine_apps/features/mall/domain/entities/mall_entities.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_bloc.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_checkout_bloc.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_event.dart';
import 'package:nine_apps/features/mall/presentation/screens/mall_cart_screen.dart';
import 'package:nine_apps/features/mall/presentation/screens/mall_checkout_screen.dart';
import 'package:nine_apps/features/profile/domain/entities/customer_address_entity.dart';
import 'package:nine_apps/features/profile/domain/entities/customer_order_summary_entity.dart';
import 'package:nine_apps/features/profile/domain/repositories/i_profile_repository.dart';
import 'package:nine_apps/features/profile/domain/usecases/profile_usecases.dart';
import 'package:nine_apps/features/profile/domain/repositories/i_customer_account_repository.dart';
import 'package:nine_apps/features/profile/presentation/blocs/account_action_cubit.dart';
import 'package:nine_apps/features/profile/presentation/blocs/profile_bloc.dart';
import 'package:nine_apps/features/profile/presentation/blocs/profile_event.dart';
import 'package:nine_apps/features/profile/presentation/screens/order_history_screen.dart';
import 'package:nine_apps/features/profile/presentation/screens/saved_addresses_screen.dart';

import '../../support/fake_account_repository.dart';

class _FakeProfileRepository implements IProfileRepository {
  @override
  Future<Either<Failure, UserEntity>> getProfile() async => Either.right(
        const UserEntity(
          id: 1,
          name: 'Aditya Pratama',
          phone: '08123456789',
          email: 'aditya@nine.id',
          referralCode: 'AP-NINE99',
          nineKoinBalance: 2450,
          isVerified: true,
        ),
      );

  @override
  Future<Either<Failure, UserEntity>> updateProfile({
    required String name,
    String? email,
  }) =>
      getProfile();

  @override
  Future<Either<Failure, void>> changePassword({
    required String newPassword,
  }) async =>
      Either.right(null);

  @override
  Future<Either<Failure, List<VoucherEntity>>> getCustomerVouchers() async =>
      Either.right(const []);

  @override
  Future<Either<Failure, List<CustomerAddressEntity>>> getAddresses() async =>
      Either.right(const [
        CustomerAddressEntity(
          id: 1,
          label: 'Rumah Utama',
          recipientName: 'Aditya Pratama',
          phone: '08123456789',
          fullAddress: 'Jl. Widara Raya No. 38',
          city: 'Jakarta Barat',
          province: 'DKI Jakarta',
          postalCode: '11460',
          isPrimary: true,
        ),
      ]);

  @override
  Future<Either<Failure, List<CustomerOrderSummaryEntity>>> getOrders() async =>
      Either.right([
        CustomerOrderSummaryEntity(
          id: 101,
          orderNumber: 'NINE-2026-88912',
          totalAmount: 1350000,
          status: 'shipped',
          createdAt: DateTime(2026, 12, 9),
          courier: 'J&T Express Reguler',
          trackingNumber: 'JT9928198271',
          itemsCount: 2,
        ),
      ]);
}

ProfileBloc _buildFakeProfileBloc() {
  final repo = _FakeProfileRepository();
  return ProfileBloc(
    getProfileUseCase: GetProfileUseCase(repo),
    updateProfileUseCase: UpdateProfileUseCase(repo),
    changePasswordUseCase: ChangePasswordUseCase(repo),
    getCustomerVouchersUseCase: GetCustomerVouchersUseCase(repo),
    getAddressesUseCase: GetAddressesUseCase(repo),
    getOrdersUseCase: GetOrdersUseCase(repo),
  )..add(const LoadProfileEvent());
}

void main() {
  group('Mall, Profile & TicketLookup Widget Coverage Tests', () {
    setUp(() async {
      await sl.reset();
      await configureDependencies();
    });

    testWidgets('MallCartScreen handles empty state, item actions, and clear cart', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mallBloc = sl<MallBloc>()
        ..add(const ClearCartEvent());

      await tester.pumpWidget(
        BlocProvider.value(
          value: mallBloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MallCartScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Keranjang Belanja Masih Kosong'), findsOneWidget);

      const product = MallProductEntity(
        id: 1,
        categoryId: 13,
        productName: 'BiLED Matrix Pro',
        name: 'BiLED Matrix Pro 3.0',
        subtitle: 'Garansi 24 Bulan',
        sku: 'BLD-300',
        price: 2000000,
        discPrice: 1850000,
      );
      mallBloc.add(const AddToCartEvent(product: product, quantity: 2));
      await tester.pumpAndSettle();

      expect(find.text('BiLED Matrix Pro 3.0'), findsOneWidget);
      expect(find.text('Keranjang Belanja'), findsOneWidget);
      // A guest signs in from the cart before checking out.
      expect(mallBloc.state.isSignedIn, isFalse);
      expect(find.text('Masuk untuk Checkout'), findsOneWidget);
      expect(find.text('Lanjut ke Checkout'), findsNothing);

      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, Hapus'));
      await tester.pumpAndSettle();
      expect(find.text('Keranjang Belanja Masih Kosong'), findsOneWidget);
    });

    testWidgets('MallCheckoutScreen shows an honest error (no invented couriers/prices) when the backend is unreachable', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mallBloc = sl<MallBloc>();
      final profileBloc = _buildFakeProfileBloc();
      addTearDown(profileBloc.close);

      mallBloc.add(
        const AddToCartEvent(
          product: MallProductEntity(
            id: 2,
            categoryId: 2,
            productName: 'Nine Lux Foglamp',
            name: 'Nine Lux Foglamp Dual-Color',
            subtitle: 'Tahan Air IP68',
            sku: 'FOG-200',
            price: 950000,
            discPrice: 850000,
          ),
        ),
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: mallBloc),
            BlocProvider.value(value: profileBloc),
            BlocProvider<MallCheckoutBloc>(create: (_) => sl<MallCheckoutBloc>()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MallCheckoutScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Checkout Pengiriman'), findsOneWidget);
      expect(find.text('Nine Lux Foglamp Dual-Color'), findsOneWidget);
      // HTTP is stubbed (400) in widget tests: payment methods/preview fail.
      expect(find.text('Checkout Belum Bisa Diproses'), findsOneWidget);
      expect(find.text('J&T Express - Reguler (Asuransi)'), findsNothing);
      expect(find.text('Ambil / Pasang di Cabang Bengkel'), findsNothing);
      expect(find.text('QRIS Nine AutoPay'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('OrderHistoryScreen, SavedAddressesScreen, and TicketLookupScreen render cleanly', (tester) async {
      tester.view.physicalSize = const Size(800, 1800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final profileBloc = _buildFakeProfileBloc();
      addTearDown(profileBloc.close);

      await tester.pumpWidget(
        BlocProvider.value(
          value: profileBloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: withAccountActions(const OrderHistoryScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Riwayat Pesanan'), findsOneWidget);
      expect(find.textContaining('NINE-2026'), findsWidgets);

      await tester.pumpWidget(
        BlocProvider.value(
          value: profileBloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: BlocProvider(
              create: (_) => AccountActionCubit(sl<ICustomerAccountRepository>()),
              child: const SavedAddressesScreen(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rumah Utama (Jakarta Barat)'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const TicketLookupScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(TicketLookupScreen), findsOneWidget);
    });
  });
}
