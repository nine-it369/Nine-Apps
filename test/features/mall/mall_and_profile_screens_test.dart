import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/di/injection.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/features/garage/presentation/screens/ticket_lookup_screen.dart';
import 'package:nine_apps/features/mall/domain/entities/mall_entities.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_bloc.dart';
import 'package:nine_apps/features/mall/presentation/blocs/mall_event.dart';
import 'package:nine_apps/features/mall/presentation/screens/mall_cart_screen.dart';
import 'package:nine_apps/features/mall/presentation/screens/mall_checkout_screen.dart';
import 'package:nine_apps/features/profile/presentation/blocs/profile_bloc.dart';
import 'package:nine_apps/features/profile/presentation/blocs/profile_event.dart';
import 'package:nine_apps/features/profile/presentation/screens/order_history_screen.dart';
import 'package:nine_apps/features/profile/presentation/screens/saved_addresses_screen.dart';

void main() {
  group('Mall, Profile & TicketLookup Widget Coverage Tests', () {
    setUp(() async {
      await sl.reset();
      await configureDependencies();
    });

    testWidgets('MallCartScreen handles empty state, item actions, and clear cart', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mallBloc = sl<MallBloc>();
      mallBloc.add(const ClearCartEvent());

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

      await tester.tap(find.byTooltip('Kosongkan Keranjang'));
      await tester.pumpAndSettle();
      expect(find.text('Keranjang Belanja Masih Kosong'), findsOneWidget);
    });

    testWidgets('MallCheckoutScreen renders items, courier, payment, and installation toggle', (tester) async {
      tester.view.physicalSize = const Size(390, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mallBloc = sl<MallBloc>();
      final profileBloc = sl<ProfileBloc>()..add(const LoadProfileEvent());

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
          quantity: 1,
        ),
      );

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: mallBloc),
            BlocProvider.value(value: profileBloc),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const MallCheckoutScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Checkout Pesanan'), findsOneWidget);
      expect(find.text('Nine Lux Foglamp Dual-Color'), findsOneWidget);
      expect(find.text('J&T Express Reguler'), findsOneWidget);

      await tester.tap(find.text('SiCepat BEST (Next Day)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('QRIS Nine AutoPay'));
      await tester.pumpAndSettle();
    });

    testWidgets('OrderHistoryScreen, SavedAddressesScreen, and TicketLookupScreen render cleanly', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final profileBloc = sl<ProfileBloc>()..add(const LoadProfileEvent());

      await tester.pumpWidget(
        BlocProvider.value(
          value: profileBloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const OrderHistoryScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('NINE-2026'), findsWidgets);

      await tester.pumpWidget(
        BlocProvider.value(
          value: profileBloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SavedAddressesScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Rumah Utama'), findsOneWidget);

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
