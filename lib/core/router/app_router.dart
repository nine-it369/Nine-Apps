import 'package:flutter/material.dart';
import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../features/accessories/presentation/blocs/accessories_bloc.dart';
import '../../features/accessories/presentation/blocs/accessories_event.dart';
import '../../features/accessories/presentation/blocs/pairing_bloc.dart';
import '../../features/accessories/presentation/screens/accessories_screen.dart';
import '../../features/accessories/presentation/screens/pairing_stepper_screen.dart';
import '../../features/dashcam/presentation/blocs/dashcam_bloc.dart';
import '../../features/dashcam/presentation/screens/dashcam_detail_screen.dart';
import '../../features/gps/presentation/blocs/gps_bloc.dart';
import '../../features/gps/presentation/screens/geofence_screen.dart';
import '../../features/gps/presentation/screens/gps_detail_screen.dart';
import '../../features/gps/presentation/screens/gps_playback_screen.dart';
import '../../features/auth/presentation/screens/forgot_password_screen.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/auth/presentation/screens/reset_password_confirm_screen.dart';
import '../../features/garage/domain/entities/booking_entity.dart';
import '../../features/garage/presentation/blocs/booking_detail_bloc.dart';
import '../../features/garage/presentation/blocs/garage_landing_bloc.dart';
import '../../features/garage/presentation/blocs/garage_landing_event.dart';
import '../../features/garage/presentation/blocs/spk_list_bloc.dart';
import '../../features/garage/presentation/blocs/spk_list_event.dart';
import '../../features/garage/presentation/booking_args.dart';
import '../../features/garage/presentation/screens/booking_stepper_screen.dart';
import '../../features/garage/presentation/screens/booking_success_screen.dart';
import '../../features/garage/presentation/screens/garage_landing_screen.dart';
import '../../features/garage/presentation/screens/spk_list_screen.dart';
import '../../features/garage/presentation/screens/ticket_lookup_screen.dart';
import '../../features/home/presentation/blocs/driveclub_bloc.dart';
import '../../features/home/presentation/blocs/driveclub_event.dart';
import '../../features/home/presentation/blocs/global_search_bloc.dart';
import '../../features/home/presentation/blocs/global_search_event.dart';
import '../../features/home/presentation/screens/driveclub_leaderboard_screen.dart';
import '../../features/home/presentation/screens/home_screen.dart';
import '../../features/home/presentation/screens/home_search_screen.dart';
import '../../features/mall/domain/entities/mall_entities.dart';
import '../../features/mall/presentation/blocs/mall_bloc.dart';
import '../../features/mall/presentation/blocs/mall_checkout_bloc.dart';
import '../../features/mall/presentation/blocs/mall_payment_bloc.dart';
import '../../features/mall/presentation/blocs/mall_product_detail_bloc.dart';
import '../../features/mall/presentation/mall_category_args.dart';
import '../../features/mall/presentation/screens/mall_cart_screen.dart';
import '../../features/mall/presentation/screens/mall_category_screen.dart';
import '../../features/mall/presentation/screens/mall_checkout_screen.dart';
import '../../features/mall/presentation/screens/mall_landing_screen.dart';
import '../../features/mall/presentation/screens/mall_payment_sse_screen.dart';
import '../../features/mall/presentation/screens/mall_product_detail_screen.dart';
import '../../features/profile/domain/entities/account_extras_entity.dart';
import '../../features/profile/domain/repositories/i_customer_account_repository.dart';
import '../../features/profile/presentation/blocs/account_action_cubit.dart';
import '../../features/profile/presentation/blocs/address_form_cubit.dart';
import '../../features/profile/presentation/blocs/koin_history_cubit.dart';
import '../../features/profile/presentation/screens/add_address_screen.dart';
import '../../features/profile/presentation/screens/change_password_screen.dart';
import '../../features/profile/presentation/screens/e_warranty_screen.dart';
import '../../features/profile/presentation/screens/edit_profile_screen.dart';
import '../../features/profile/presentation/screens/family_screen.dart';
import '../../features/profile/presentation/screens/invoices_screen.dart';
import '../../features/profile/presentation/screens/loyalty_points_screen.dart';
import '../../features/profile/presentation/screens/order_history_screen.dart';
import '../../features/profile/presentation/screens/profile_screen.dart';
import '../../features/profile/presentation/screens/saved_addresses_screen.dart';
import '../../features/profile/presentation/screens/vehicle_health_screen.dart';
import '../../features/profile/presentation/screens/vouchers_screen.dart';
import '../../features/smart_lighting/presentation/blocs/smart_lighting_bloc.dart';
import '../../features/smart_lighting/presentation/screens/sensor_override_screen.dart';
import '../../features/smart_lighting/presentation/screens/smart_lamp_studio_screen.dart';
import '../../shared/widgets/layout/centered_message.dart';
import '../../shared/widgets/navigation/main_navigation_shell.dart';
import '../../shared/widgets/navigation/open_sheets.dart';
import '../theme/app_colors.dart';
import '../di/injection.dart';
import 'route_names.dart';
import '../../shared/widgets/layout/message_card.dart';

class AppRouter {
  AppRouter._();

  static final GoRouter router = GoRouter(
    initialLocation: RouteNames.home,
    errorBuilder: (context, state) => Scaffold(
      backgroundColor: AppColors.canvas,
      body: CenteredMessage(
        child: NineMessageCard.error(
          title: 'Halaman Tidak Ditemukan',
          message: 'Tautan ini tidak tersedia di aplikasi.',
          retryLabel: 'Ke Beranda',
          onRetry: () => context.go(RouteNames.home),
        ),
      ),
    ),
    routes: [
      // StatefulShellRoute with 4 Dock Branches: Home, Aksesoris, Mall, Profile
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainNavigationShell(navigationShell: navigationShell);
        },
        branches: [
          // Branch 0: Home
          StatefulShellBranch(
            observers: [SheetObserver()],
            routes: [
              GoRoute(
                path: RouteNames.home,
                name: 'home',
                builder: (context, state) => const HomeScreen(),
              ),
            ],
          ),
          // Branch 1: Aksesoris
          StatefulShellBranch(
            observers: [SheetObserver()],
            routes: [
              GoRoute(
                path: RouteNames.accessories,
                name: 'accessories',
                builder: (context, state) => BlocProvider<AccessoriesBloc>(
                  create: (_) => sl<AccessoriesBloc>()..add(const LoadAccessoriesHubEvent()),
                  child: const AccessoriesScreen(),
                ),
              ),
            ],
          ),
          // Branch 2: Mall
          StatefulShellBranch(
            observers: [SheetObserver()],
            routes: [
              GoRoute(
                path: RouteNames.mall,
                name: 'mall',
                builder: (context, state) => const MallLandingScreen(),
              ),
            ],
          ),
          // Branch 3: Profile
          StatefulShellBranch(
            observers: [SheetObserver()],
            routes: [
              GoRoute(
                path: RouteNames.profile,
                name: 'profile',
                builder: (context, state) => ProfileScreen(extras: sl<AccountExtrasEntity>()),
              ),
            ],
          ),
        ],
      ),

      // Standalone & Dedicated Flows
      GoRoute(
        path: RouteNames.homeSearch,
        name: 'homeSearch',
        builder: (context, state) => BlocProvider<GlobalSearchBloc>(
          create: (_) => sl<GlobalSearchBloc>()..add(const LoadGlobalSearchEvent()),
          child: const HomeSearchScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.driveClubLeaderboard,
        name: 'driveClubLeaderboard',
        builder: (context, state) => BlocProvider<DriveClubBloc>(
          create: (_) => sl<DriveClubBloc>()..add(const LoadDriveClubEvent()),
          child: const DriveClubLeaderboardScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.garage,
        name: 'garage',
        builder: (context, state) => MultiBlocProvider(
          providers: [
            BlocProvider<GarageLandingBloc>(
              create: (_) => sl<GarageLandingBloc>()..add(const LoadGarageLandingEvent()),
            ),
            BlocProvider<BookingDetailBloc>(create: (_) => sl<BookingDetailBloc>()),
          ],
          child: const GarageLandingScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.garageSpk,
        name: 'garageSpk',
        builder: (context, state) => MultiBlocProvider(
          providers: [
            BlocProvider<SpkListBloc>(
              create: (_) => sl<SpkListBloc>()..add(const LoadSpkListEvent()),
            ),
            BlocProvider<BookingDetailBloc>(create: (_) => sl<BookingDetailBloc>()),
          ],
          child: const SpkListScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.booking,
        name: 'booking',
        builder: (context, state) {
          final extra = state.extra;
          return BookingStepperScreen(
            args: switch (extra) {
              final BookingArgs args => args,
              final String ticket => BookingArgs(ticket: ticket),
              _ => const BookingArgs(),
            },
          );
        },
      ),
      GoRoute(
        path: RouteNames.bookingSuccess,
        name: 'bookingSuccess',
        builder: (context, state) {
          final booking = state.extra as BookingEntity?;
          return BookingSuccessScreen(booking: booking);
        },
      ),
      GoRoute(
        path: RouteNames.ticketLookup,
        name: 'ticketLookup',
        builder: (context, state) {
          final ticket = state.extra as String?;
          return TicketLookupScreen(initialTicket: ticket);
        },
      ),
      GoRoute(
        path: RouteNames.smartLampStudio,
        name: 'smartLampStudio',
        builder: (context, state) => BlocProvider.value(
          value: sl<SmartLightingBloc>(),
          child: const SmartLampStudioScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.sensorOverride,
        name: 'sensorOverride',
        builder: (context, state) => BlocProvider.value(
          value: sl<SmartLightingBloc>(),
          child: const SensorOverrideScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.iotGps,
        name: 'iotGps',
        builder: (context, state) {
          final gpsBloc = sl<GpsBloc>();
          if (gpsBloc.state.status == GpsLoadStatus.initial) {
            gpsBloc.add(const LoadGpsOverviewEvent());
          }
          return BlocProvider.value(
            value: gpsBloc,
            child: const GpsDetailScreen(),
          );
        },
      ),
      GoRoute(
        path: RouteNames.iotGeofence,
        name: 'iotGeofence',
        builder: (context, state) {
          final gpsBloc = sl<GpsBloc>();
          if (gpsBloc.state.status == GpsLoadStatus.initial) {
            gpsBloc.add(const LoadGpsOverviewEvent());
          }
          return BlocProvider.value(
            value: gpsBloc,
            child: const GeofenceScreen(),
          );
        },
      ),
      GoRoute(
        path: RouteNames.iotGpsPlayback,
        name: 'iotGpsPlayback',
        builder: (context, state) {
          final gpsBloc = sl<GpsBloc>();
          if (gpsBloc.state.status == GpsLoadStatus.initial) {
            gpsBloc.add(const LoadGpsOverviewEvent());
          }
          return BlocProvider.value(
            value: gpsBloc,
            child: const GpsPlaybackScreen(),
          );
        },
      ),
      GoRoute(
        path: RouteNames.iotDashcam,
        name: 'iotDashcam',
        builder: (context, state) => BlocProvider<DashcamBloc>(
          create: (_) => sl<DashcamBloc>()..add(const LoadDashcamEvent()),
          child: const DashcamDetailScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.iotPairing,
        name: 'iotPairing',
        builder: (context, state) => BlocProvider<PairingBloc>(
          create: (_) => sl<PairingBloc>()..add(const LoadPairingOptionsEvent()),
          child: const PairingStepperScreen(),
        ),
      ),

      // Profile Sub-Screens
      GoRoute(
        path: RouteNames.editProfile,
        name: 'editProfile',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: RouteNames.changePassword,
        name: 'changePassword',
        builder: (context, state) => const ChangePasswordScreen(),
      ),
      GoRoute(
        path: RouteNames.vouchers,
        name: 'vouchers',
        builder: (context, state) => BlocProvider<AccountActionCubit>(
          create: (_) => AccountActionCubit(sl<ICustomerAccountRepository>()),
          child: const VouchersScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.loyalty,
        name: 'loyalty',
        builder: (context, state) => BlocProvider<KoinHistoryCubit>(
          create: (_) {
            final cubit = KoinHistoryCubit(sl<ICustomerAccountRepository>());
            unawaited(cubit.load());
            return cubit;
          },
          child: const LoyaltyPointsScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.savedAddresses,
        name: 'savedAddresses',
        builder: (context, state) => BlocProvider<AccountActionCubit>(
          create: (_) => AccountActionCubit(sl<ICustomerAccountRepository>()),
          child: const SavedAddressesScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.addAddress,
        name: 'addAddress',
        builder: (context, state) => BlocProvider<AddressFormCubit>(
          create: (_) {
            final cubit = AddressFormCubit(sl<ICustomerAccountRepository>());
            unawaited(cubit.start());
            return cubit;
          },
          child: const AddAddressScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.family,
        name: 'family',
        builder: (context, state) => FamilyScreen(family: sl<AccountExtrasEntity>().family),
      ),
      GoRoute(
        path: RouteNames.eWarranty,
        name: 'eWarranty',
        builder: (context, state) =>
            EWarrantyScreen(warranty: sl<AccountExtrasEntity>().warranty),
      ),
      GoRoute(
        path: RouteNames.vehicleHealth,
        name: 'vehicleHealth',
        builder: (context, state) =>
            VehicleHealthScreen(health: sl<AccountExtrasEntity>().health),
      ),
      GoRoute(
        path: RouteNames.invoices,
        name: 'invoices',
        builder: (context, state) => const InvoicesScreen(),
      ),
      GoRoute(
        path: RouteNames.orderHistory,
        name: 'orderHistory',
        builder: (context, state) => BlocProvider<AccountActionCubit>(
          create: (_) => AccountActionCubit(sl<ICustomerAccountRepository>()),
          child: const OrderHistoryScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.mallCategory,
        name: 'mallCategory',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '0') ?? 0;
          final extra = state.extra;
          return MallCategoryScreen(
            categoryId: id,
            args: extra is MallCategoryArgs ? extra : null,
          );
        },
      ),
      GoRoute(
        path: RouteNames.mallProductDetail,
        name: 'mallProductDetail',
        builder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '0') ?? 0;
          final extra = state.extra;
          final initialProduct = extra is MallProductEntity ? extra : null;
          return BlocProvider<MallProductDetailBloc>(
            create: (_) => sl<MallProductDetailBloc>()
              ..add(
                LoadMallProductDetailEvent(
                  productId: id,
                  warehouseId: sl<MallBloc>().state.selectedWarehouse?.id,
                  initialProduct: initialProduct,
                ),
              ),
            child: const MallProductDetailScreen(),
          );
        },
      ),
      GoRoute(
        path: RouteNames.mallCart,
        name: 'mallCart',
        builder: (context, state) => const MallCartScreen(),
      ),
      GoRoute(
        path: RouteNames.mallCheckout,
        name: 'mallCheckout',
        builder: (context, state) => BlocProvider<MallCheckoutBloc>(
          create: (_) => sl<MallCheckoutBloc>(),
          child: const MallCheckoutScreen(),
        ),
      ),
      GoRoute(
        path: RouteNames.mallPayment,
        name: 'mallPayment',
        builder: (context, state) {
          // Deep links / "Bayar Sekarang" pass only the order number; the real
          // instructions are then fetched from GET /payments/:orderNumber.
          final orderNumber = state.pathParameters['orderId'] ?? '';
          final extra = state.extra;
          final session = extra is MallPaymentSessionEntity ? extra : null;
          return BlocProvider<MallPaymentBloc>(
            create: (_) => sl<MallPaymentBloc>()
              ..add(StartMallPaymentWatchEvent(orderNumber, session: session)),
            child: const MallPaymentSseScreen(),
          );
        },
      ),
      GoRoute(
        path: RouteNames.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: RouteNames.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: RouteNames.forgotPassword,
        name: 'forgotPassword',
        builder: (context, state) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: RouteNames.resetPasswordConfirm,
        name: 'resetPasswordConfirm',
        builder: (context, state) => const ResetPasswordConfirmScreen(),
      ),
    ],
  );
}
