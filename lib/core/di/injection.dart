import 'package:get_it/get_it.dart';
import '../config/env_config.dart';
import '../network/api_client.dart';
import '../../features/accessories/data/datasources/accessories_data_source.dart';
import '../../features/accessories/data/repositories/accessories_repository_impl.dart';
import '../../features/accessories/domain/repositories/i_accessories_repository.dart';
import '../../features/accessories/domain/usecases/get_accessory_hub_summary_usecase.dart';
import '../../features/accessories/domain/usecases/pairing_usecases.dart';
import '../../features/accessories/presentation/blocs/accessories_bloc.dart';
import '../../features/accessories/presentation/blocs/pairing_bloc.dart';
import '../../features/dashcam/data/datasources/dashcam_data_source.dart';
import '../../features/dashcam/data/repositories/dashcam_repository_impl.dart';
import '../../features/dashcam/domain/repositories/i_dashcam_repository.dart';
import '../../features/dashcam/domain/usecases/dashcam_usecases.dart';
import '../../features/dashcam/presentation/blocs/dashcam_bloc.dart';
import '../../features/gps/data/datasources/gps_data_source.dart';
import '../../features/gps/data/repositories/gps_repository_impl.dart';
import '../../features/gps/domain/repositories/i_gps_repository.dart';
import '../../features/gps/domain/usecases/gps_usecases.dart';
import '../../features/gps/presentation/blocs/gps_bloc.dart';
import '../../features/auth/data/datasources/auth_local_datasource.dart';
import '../../features/auth/data/datasources/auth_remote_datasource.dart';
import '../../features/auth/data/repositories/auth_repository_impl.dart';
import '../../features/auth/domain/repositories/i_auth_repository.dart';
import '../../features/auth/domain/usecases/auth_usecases.dart';
import '../../features/auth/presentation/blocs/auth_bloc.dart';
import '../../features/auth/presentation/blocs/auth_event.dart';
import '../../features/auth/presentation/blocs/auth_state.dart';
import '../../features/garage/data/datasources/garage_remote_datasource.dart';
import '../../features/garage/data/datasources/garage_sse_datasource.dart';
import '../../features/garage/data/repositories/garage_repository_impl.dart';
import '../../features/garage/domain/repositories/i_garage_repository.dart';
import '../../features/garage/domain/usecases/cancel_preview_booking_usecase.dart';
import '../../features/garage/domain/usecases/get_availability_usecase.dart';
import '../../features/garage/domain/usecases/get_booking_by_ticket_usecase.dart';
import '../../features/garage/domain/usecases/get_customer_bookings_usecase.dart';
import '../../features/garage/domain/usecases/get_packages_usecase.dart';
import '../../features/garage/domain/usecases/get_services_usecase.dart';
import '../../features/garage/domain/usecases/get_variants_usecase.dart';
import '../../features/garage/domain/usecases/claim_voucher_usecase.dart';
import '../../features/garage/domain/usecases/get_vouchers_usecase.dart';
import '../../features/garage/domain/usecases/get_workshops_usecase.dart';
import '../../features/garage/domain/usecases/preview_booking_usecase.dart';
import '../../features/garage/domain/usecases/search_regencies_usecase.dart';
import '../../features/garage/domain/usecases/submit_booking_usecase.dart';
import '../../features/garage/domain/usecases/update_booking_usecase.dart';
import '../../features/garage/domain/usecases/validate_voucher_usecase.dart';
import '../../features/garage/presentation/blocs/booking_bloc.dart';
import '../../features/garage/presentation/blocs/booking_detail_bloc.dart';
import '../../features/garage/presentation/blocs/garage_landing_bloc.dart';
import '../../features/garage/presentation/blocs/spk_list_bloc.dart';
import '../../features/home/data/datasources/home_data_source.dart';
import '../../features/home/data/repositories/home_repository_impl.dart';
import '../../features/home/domain/repositories/i_home_repository.dart';
import '../../features/home/domain/usecases/home_usecases.dart';
import '../../features/home/presentation/blocs/driveclub_bloc.dart';
import '../../features/home/presentation/blocs/global_search_bloc.dart';
import '../../features/home/presentation/blocs/home_bloc.dart';
import '../../features/mall/data/datasources/mall_payment_sse_datasource.dart';
import '../../features/mall/data/datasources/mall_remote_datasource.dart';
import '../../features/mall/data/repositories/mall_repository_impl.dart';
import '../../features/mall/domain/repositories/i_mall_repository.dart';
import '../../features/mall/domain/usecases/mall_usecases.dart';
import '../../features/mall/presentation/blocs/mall_bloc.dart';
import '../../features/mall/presentation/blocs/mall_checkout_bloc.dart';
import '../../features/mall/presentation/blocs/mall_event.dart';
import '../../features/mall/presentation/blocs/mall_payment_bloc.dart';
import '../../features/mall/presentation/blocs/mall_product_detail_bloc.dart';
import '../../features/profile/data/datasources/account_extras_demo.dart';
import '../../features/profile/data/datasources/customer_account_remote_datasource.dart';
import '../../features/profile/data/datasources/profile_demo_datasource.dart';
import '../../features/profile/data/datasources/profile_remote_datasource.dart';
import '../../features/profile/data/repositories/customer_account_repository_impl.dart';
import '../../features/profile/data/repositories/profile_repository_impl.dart';
import '../../features/profile/domain/entities/account_extras_entity.dart';
import '../../features/profile/domain/repositories/i_customer_account_repository.dart';
import '../../features/profile/domain/repositories/i_profile_repository.dart';
import '../../features/profile/domain/usecases/profile_usecases.dart';
import '../../features/profile/presentation/blocs/profile_bloc.dart';
import '../../features/profile/presentation/blocs/profile_event.dart';
import '../../features/smart_lighting/data/datasources/led_ble_datasource.dart';
import '../../features/smart_lighting/data/repositories/smart_lighting_repository_impl.dart';
import '../../features/smart_lighting/domain/repositories/i_smart_lighting_repository.dart';
import '../../features/smart_lighting/domain/usecases/connect_led_device_usecase.dart';
import '../../features/smart_lighting/domain/usecases/send_led_color_usecase.dart';
import '../../features/smart_lighting/domain/usecases/smart_lamp_commands_usecases.dart';
import '../../features/smart_lighting/presentation/blocs/smart_lighting_bloc.dart';
import '../../features/smart_lighting/presentation/blocs/smart_lighting_event.dart';

final sl = GetIt.instance;

void _registerSingletonIfAbsent<T extends Object>(
  T Function() factoryFunc, {
  String? instanceName,
}) {
  if (!sl.isRegistered<T>(instanceName: instanceName)) {
    sl.registerLazySingleton<T>(factoryFunc, instanceName: instanceName);
  }
}

void _registerFactoryIfAbsent<T extends Object>(T Function() factoryFunc) {
  if (!sl.isRegistered<T>()) {
    sl.registerFactory<T>(factoryFunc);
  }
}

/// Registers any missing dependencies idempotently. Safe across cold startup,
/// Hot Reload, and repeated test setup without overwriting existing fakes.
void ensureDependenciesRegistered() {
  // 1. Core Network (Dual ApiClient: Garage :8080 & Mall :8081 with Shared Auth Token)
  _registerSingletonIfAbsent<ApiClient>(
    () => ApiClient.create(customBaseUrl: EnvConfig.current.apiBaseUrl),
  );
  _registerSingletonIfAbsent<ApiClient>(
    () => ApiClient.create(
      customBaseUrl: EnvConfig.current.mallApiBaseUrl,
      sharedAuth: sl<ApiClient>().authInterceptor,
    ),
    instanceName: 'mallApiClient',
  );

  // 2. Data Sources
  _registerSingletonIfAbsent<IGarageRemoteDataSource>(
    () => GarageRemoteDataSourceImpl(sl<ApiClient>()),
  );
  _registerSingletonIfAbsent<IGarageSseDataSource>(
    () => GarageSseDataSourceImpl(sl<ApiClient>()),
  );
  _registerSingletonIfAbsent<ILedBleDataSource>(
    () => SimulatedLedBleDataSourceImpl(),
  );
  _registerSingletonIfAbsent<IAuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(
      sl<ApiClient>(),
      mallClient: sl<ApiClient>(instanceName: 'mallApiClient'),
    ),
  );
  _registerSingletonIfAbsent<IAuthLocalDataSource>(
    () => AuthLocalDataSourceImpl(sl<ApiClient>()),
  );
  _registerSingletonIfAbsent<IProfileRemoteDataSource>(
    () => ProfileRemoteDataSourceImpl(
      sl<ApiClient>(),
      sl<ApiClient>(instanceName: 'mallApiClient'),
    ),
  );
  _registerSingletonIfAbsent<IMallRemoteDataSource>(
    () => MallRemoteDataSourceImpl(sl<ApiClient>(instanceName: 'mallApiClient')),
  );
  _registerSingletonIfAbsent<IMallPaymentSseDataSource>(
    () => MallPaymentSseDataSourceImpl(
      sl<ApiClient>(instanceName: 'mallApiClient'),
    ),
  );
  _registerSingletonIfAbsent<IAccessoriesDataSource>(
    () => EnvConfig.current.isDev
        ? AccessoriesDemoDataSource()
        : const AccessoriesUnavailableDataSource(),
  );
  _registerSingletonIfAbsent<IGpsDataSource>(
    () => EnvConfig.current.isDev
        ? GpsDemoDataSource()
        : const GpsUnavailableDataSource(),
  );
  _registerSingletonIfAbsent<IDashcamDataSource>(
    () => EnvConfig.current.isDev
        ? DashcamDemoDataSource()
        : const DashcamUnavailableDataSource(),
  );
  _registerSingletonIfAbsent<IHomeDataSource>(
    () => EnvConfig.current.isDev
        ? HomeDemoDataSource()
        : const HomeUnavailableDataSource(),
  );

  // 3. Repositories
  _registerSingletonIfAbsent<IGarageRepository>(
    () => GarageRepositoryImpl(sl<IGarageRemoteDataSource>()),
  );
  _registerSingletonIfAbsent<ISmartLightingRepository>(
    () => SmartLightingRepositoryImpl(sl<ILedBleDataSource>()),
  );
  _registerSingletonIfAbsent<IAuthRepository>(
    () => AuthRepositoryImpl(
      remoteDataSource: sl<IAuthRemoteDataSource>(),
      localDataSource: sl<IAuthLocalDataSource>(),
    ),
  );
  _registerSingletonIfAbsent<IProfileRepository>(
    () => ProfileRepositoryImpl(
      sl<IProfileRemoteDataSource>(),
      // Demo fallback only for local development (Agents.md: no silent fakes in staging/prod).
      demoDataSource: EnvConfig.current.isDev ? const ProfileDemoDataSource() : null,
    ),
  );
  final mallRepository = MallRepositoryImpl(
    sl<IMallRemoteDataSource>(),
    paymentStream: sl<IMallPaymentSseDataSource>(),
  );
  _registerSingletonIfAbsent<IMallRepository>(() => mallRepository);
  _registerSingletonIfAbsent<IMallCartRepository>(() => mallRepository);
  _registerSingletonIfAbsent<IAccessoriesRepository>(
    () => AccessoriesRepositoryImpl(sl<IAccessoriesDataSource>()),
  );
  _registerSingletonIfAbsent<IGpsRepository>(
    () => GpsRepositoryImpl(sl<IGpsDataSource>()),
  );
  _registerSingletonIfAbsent<IDashcamRepository>(
    () => DashcamRepositoryImpl(sl<IDashcamDataSource>()),
  );
  _registerSingletonIfAbsent<IHomeRepository>(
    () => HomeRepositoryImpl(sl<IHomeDataSource>()),
  );

  // 4. Use Cases - Garage
  _registerSingletonIfAbsent<GetWorkshopsUseCase>(
    () => GetWorkshopsUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<GetServicesUseCase>(
    () => GetServicesUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<GetPackagesUseCase>(
    () => GetPackagesUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<GetVariantsUseCase>(
    () => GetVariantsUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<SearchRegenciesUseCase>(
    () => SearchRegenciesUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<GetAvailabilityUseCase>(
    () => GetAvailabilityUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<PreviewBookingUseCase>(
    () => PreviewBookingUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<CancelPreviewBookingUseCase>(
    () => CancelPreviewBookingUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<GetVouchersUseCase>(
    () => GetVouchersUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<ClaimVoucherUseCase>(
    () => ClaimVoucherUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<ValidateVoucherUseCase>(
    () => ValidateVoucherUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<SubmitBookingUseCase>(
    () => SubmitBookingUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<UpdateBookingUseCase>(
    () => UpdateBookingUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<GetBookingByTicketUseCase>(
    () => GetBookingByTicketUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<GetCustomerBookingsUseCase>(
    () => GetCustomerBookingsUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<GetCustomerBookingDetailUseCase>(
    () => GetCustomerBookingDetailUseCase(sl<IGarageRepository>()),
  );
  _registerSingletonIfAbsent<GetGarageCategoriesUseCase>(
    () => GetGarageCategoriesUseCase(sl<IGarageRepository>()),
  );

  // 4b. Use Cases - Smart Lighting IoT
  _registerSingletonIfAbsent<ScanLedDevicesUseCase>(
    () => ScanLedDevicesUseCase(sl<ISmartLightingRepository>()),
  );
  _registerSingletonIfAbsent<ConnectLedDeviceUseCase>(
    () => ConnectLedDeviceUseCase(sl<ISmartLightingRepository>()),
  );
  _registerSingletonIfAbsent<SendLampPowerUseCase>(
    () => SendLampPowerUseCase(sl<ISmartLightingRepository>()),
  );
  _registerSingletonIfAbsent<SendLedColorUseCase>(
    () => SendLedColorUseCase(sl<ISmartLightingRepository>()),
  );
  _registerSingletonIfAbsent<SendLampModeUseCase>(
    () => SendLampModeUseCase(sl<ISmartLightingRepository>()),
  );
  _registerSingletonIfAbsent<SendRunningTextUseCase>(
    () => SendRunningTextUseCase(sl<ISmartLightingRepository>()),
  );
  _registerSingletonIfAbsent<SendLampSettingUseCase>(
    () => SendLampSettingUseCase(sl<ISmartLightingRepository>()),
  );

  // 4c. Use Cases - Auth
  _registerSingletonIfAbsent<LoginUseCase>(
    () => LoginUseCase(sl<IAuthRepository>()),
  );
  _registerSingletonIfAbsent<RegisterUseCase>(
    () => RegisterUseCase(sl<IAuthRepository>()),
  );
  _registerSingletonIfAbsent<CheckWhatsappVerificationUseCase>(
    () => CheckWhatsappVerificationUseCase(sl<IAuthRepository>()),
  );
  _registerSingletonIfAbsent<VerifyRegistrationUseCase>(
    () => VerifyRegistrationUseCase(sl<IAuthRepository>()),
  );
  _registerSingletonIfAbsent<RequestPasswordResetUseCase>(
    () => RequestPasswordResetUseCase(sl<IAuthRepository>()),
  );
  _registerSingletonIfAbsent<ConfirmPasswordResetUseCase>(
    () => ConfirmPasswordResetUseCase(sl<IAuthRepository>()),
  );
  _registerSingletonIfAbsent<GetCurrentUserUseCase>(
    () => GetCurrentUserUseCase(sl<IAuthRepository>()),
  );
  _registerSingletonIfAbsent<LogoutUseCase>(
    () => LogoutUseCase(sl<IAuthRepository>()),
  );

  _registerSingletonIfAbsent<ICustomerAccountRepository>(
    () => CustomerAccountRepositoryImpl(
      CustomerAccountRemoteDataSource(
        garageClient: sl<ApiClient>(),
        mallClient: sl<ApiClient>(instanceName: 'mallApiClient'),
      ),
      demoKoinHistory: EnvConfig.current.isDev ? koinHistoryDemo : null,
    ),
  );
  // Family, warranty and vehicle health have no backend yet.
  _registerSingletonIfAbsent<AccountExtrasEntity>(
    () => EnvConfig.current.isDev ? accountExtrasDemo : const AccountExtrasEntity(),
  );

  // 4d. Use Cases - Profile
  _registerSingletonIfAbsent<GetProfileUseCase>(
    () => GetProfileUseCase(sl<IProfileRepository>()),
  );
  _registerSingletonIfAbsent<UpdateProfileUseCase>(
    () => UpdateProfileUseCase(sl<IProfileRepository>()),
  );
  _registerSingletonIfAbsent<ChangePasswordUseCase>(
    () => ChangePasswordUseCase(sl<IProfileRepository>()),
  );
  _registerSingletonIfAbsent<GetCustomerVouchersUseCase>(
    () => GetCustomerVouchersUseCase(sl<IProfileRepository>()),
  );
  _registerSingletonIfAbsent<GetAddressesUseCase>(
    () => GetAddressesUseCase(sl<IProfileRepository>()),
  );
  _registerSingletonIfAbsent<GetOrdersUseCase>(
    () => GetOrdersUseCase(sl<IProfileRepository>()),
  );

  // 4e. Use Cases - Mall
  _registerSingletonIfAbsent<MallCartUseCases>(
    () => MallCartUseCases(sl<IMallCartRepository>()),
  );
  _registerSingletonIfAbsent<GetMallHomeDataUseCase>(
    () => GetMallHomeDataUseCase(sl<IMallRepository>()),
  );
  _registerSingletonIfAbsent<GetMallProductDetailUseCase>(
    () => GetMallProductDetailUseCase(sl<IMallRepository>()),
  );
  _registerSingletonIfAbsent<GetMallProductReviewsUseCase>(
    () => GetMallProductReviewsUseCase(sl<IMallRepository>()),
  );
  _registerSingletonIfAbsent<CreateMallOrderUseCase>(
    () => CreateMallOrderUseCase(sl<IMallRepository>()),
  );
  _registerSingletonIfAbsent<GetMallPaymentMethodsUseCase>(
    () => GetMallPaymentMethodsUseCase(sl<IMallRepository>()),
  );
  _registerSingletonIfAbsent<PreviewMallOrderUseCase>(
    () => PreviewMallOrderUseCase(sl<IMallRepository>()),
  );
  _registerSingletonIfAbsent<GetMallPaymentUseCase>(
    () => GetMallPaymentUseCase(sl<IMallRepository>()),
  );
  _registerSingletonIfAbsent<WatchMallPaymentUseCase>(
    () => WatchMallPaymentUseCase(sl<IMallRepository>()),
  );
  _registerSingletonIfAbsent<TrackMallShipmentUseCase>(
    () => TrackMallShipmentUseCase(sl<IMallRepository>()),
  );

  // 4f. Use Cases - Accessories Hub, GPS & Dashcam IoT
  _registerSingletonIfAbsent<GetAccessoryHubSummaryUseCase>(
    () => GetAccessoryHubSummaryUseCase(sl<IAccessoriesRepository>()),
  );
  _registerSingletonIfAbsent<GetPairingVehiclesUseCase>(
    () => GetPairingVehiclesUseCase(sl<IAccessoriesRepository>()),
  );
  _registerSingletonIfAbsent<LookupPairingDeviceUseCase>(
    () => LookupPairingDeviceUseCase(sl<IAccessoriesRepository>()),
  );
  _registerSingletonIfAbsent<GetGpsOverviewUseCase>(
    () => GetGpsOverviewUseCase(sl<IGpsRepository>()),
  );
  _registerSingletonIfAbsent<RefreshGpsTelemetryUseCase>(
    () => RefreshGpsTelemetryUseCase(sl<IGpsRepository>()),
  );
  _registerSingletonIfAbsent<SaveGeofenceZoneUseCase>(
    () => SaveGeofenceZoneUseCase(sl<IGpsRepository>()),
  );
  _registerSingletonIfAbsent<CreateGpsShareLinkUseCase>(
    () => CreateGpsShareLinkUseCase(sl<IGpsRepository>()),
  );
  _registerSingletonIfAbsent<RevokeGpsShareLinkUseCase>(
    () => RevokeGpsShareLinkUseCase(sl<IGpsRepository>()),
  );
  _registerSingletonIfAbsent<GetDashcamStatusUseCase>(
    () => GetDashcamStatusUseCase(sl<IDashcamRepository>()),
  );
  _registerSingletonIfAbsent<CaptureDashcamSnapshotUseCase>(
    () => CaptureDashcamSnapshotUseCase(sl<IDashcamRepository>()),
  );

  // 4g. Use Cases - Home Cockpit, Global Search & DriveClub
  _registerSingletonIfAbsent<GetHomeCockpitUseCase>(
    () => GetHomeCockpitUseCase(sl<IHomeRepository>()),
  );
  _registerSingletonIfAbsent<RefreshHomeGpsUseCase>(
    () => RefreshHomeGpsUseCase(sl<IHomeRepository>()),
  );
  _registerSingletonIfAbsent<GetGlobalSearchCatalogUseCase>(
    () => GetGlobalSearchCatalogUseCase(sl<IHomeRepository>()),
  );
  _registerSingletonIfAbsent<GetDriveClubLeaderboardUseCase>(
    () => GetDriveClubLeaderboardUseCase(sl<IHomeRepository>()),
  );

  // 5. BLoCs
  _registerFactoryIfAbsent<BookingBloc>(
    () => BookingBloc(
      getWorkshopsUseCase: sl<GetWorkshopsUseCase>(),
      getServicesUseCase: sl<GetServicesUseCase>(),
      getPackagesUseCase: sl<GetPackagesUseCase>(),
      getVariantsUseCase: sl<GetVariantsUseCase>(),
      searchRegenciesUseCase: sl<SearchRegenciesUseCase>(),
      getAvailabilityUseCase: sl<GetAvailabilityUseCase>(),
      previewBookingUseCase: sl<PreviewBookingUseCase>(),
      cancelPreviewBookingUseCase: sl<CancelPreviewBookingUseCase>(),
      getVouchersUseCase: sl<GetVouchersUseCase>(),
      claimVoucherUseCase: sl<ClaimVoucherUseCase>(),
      validateVoucherUseCase: sl<ValidateVoucherUseCase>(),
      submitBookingUseCase: sl<SubmitBookingUseCase>(),
      updateBookingUseCase: sl<UpdateBookingUseCase>(),
      getBookingByTicketUseCase: sl<GetBookingByTicketUseCase>(),
      sseDataSource: sl<IGarageSseDataSource>(),
    ),
  );
  _registerFactoryIfAbsent<GarageLandingBloc>(
    () => GarageLandingBloc(
      getWorkshopsUseCase: sl<GetWorkshopsUseCase>(),
      getPackagesUseCase: sl<GetPackagesUseCase>(),
      getVouchersUseCase: sl<GetVouchersUseCase>(),
      getVariantsUseCase: sl<GetVariantsUseCase>(),
      getCategoriesUseCase: sl<GetGarageCategoriesUseCase>(),
      getCustomerBookingsUseCase: sl<GetCustomerBookingsUseCase>(),
    ),
  );
  _registerFactoryIfAbsent<BookingDetailBloc>(
    () => BookingDetailBloc(getDetailUseCase: sl<GetCustomerBookingDetailUseCase>()),
  );
  _registerFactoryIfAbsent<SpkListBloc>(
    () => SpkListBloc(
      getCustomerBookingsUseCase: sl<GetCustomerBookingsUseCase>(),
    ),
  );
  _registerSingletonIfAbsent<SmartLightingBloc>(
    () => SmartLightingBloc(
      scanDevicesUseCase: sl<ScanLedDevicesUseCase>(),
      connectDeviceUseCase: sl<ConnectLedDeviceUseCase>(),
      sendPowerUseCase: sl<SendLampPowerUseCase>(),
      sendColorUseCase: sl<SendLedColorUseCase>(),
      sendModeUseCase: sl<SendLampModeUseCase>(),
      sendRunningTextUseCase: sl<SendRunningTextUseCase>(),
      sendSettingUseCase: sl<SendLampSettingUseCase>(),
      repository: sl<ISmartLightingRepository>(),
    )..add(const InitSmartLightingEvent()),
  );
  _registerSingletonIfAbsent<AuthBloc>(
    () => AuthBloc(
      loginUseCase: sl<LoginUseCase>(),
      registerUseCase: sl<RegisterUseCase>(),
      checkVerificationUseCase: sl<CheckWhatsappVerificationUseCase>(),
      verifyRegistrationUseCase: sl<VerifyRegistrationUseCase>(),
      requestPasswordResetUseCase: sl<RequestPasswordResetUseCase>(),
      confirmPasswordResetUseCase: sl<ConfirmPasswordResetUseCase>(),
      getCurrentUserUseCase: sl<GetCurrentUserUseCase>(),
      logoutUseCase: sl<LogoutUseCase>(),
    )..add(const CheckAuthSessionEvent()),
  );
  _registerSingletonIfAbsent<ProfileBloc>(_createProfileBloc);
  _registerSingletonIfAbsent<MallBloc>(_createMallBloc);
  _registerFactoryIfAbsent<MallProductDetailBloc>(
    () => MallProductDetailBloc(
      getDetailUseCase: sl<GetMallProductDetailUseCase>(),
      getReviewsUseCase: sl<GetMallProductReviewsUseCase>(),
    ),
  );
  _registerFactoryIfAbsent<MallPaymentBloc>(
    () => MallPaymentBloc(
      getPaymentUseCase: sl<GetMallPaymentUseCase>(),
      watchPaymentUseCase: sl<WatchMallPaymentUseCase>(),
    ),
  );
  _registerFactoryIfAbsent<MallCheckoutBloc>(
    () => MallCheckoutBloc(
      getPaymentMethodsUseCase: sl<GetMallPaymentMethodsUseCase>(),
      previewOrderUseCase: sl<PreviewMallOrderUseCase>(),
      createOrderUseCase: sl<CreateMallOrderUseCase>(),
    ),
  );
  _registerFactoryIfAbsent<AccessoriesBloc>(
    () => AccessoriesBloc(
      getAccessoryHubSummaryUseCase: sl<GetAccessoryHubSummaryUseCase>(),
    ),
  );
  _registerFactoryIfAbsent<PairingBloc>(
    () => PairingBloc(
      getPairingVehiclesUseCase: sl<GetPairingVehiclesUseCase>(),
      lookupPairingDeviceUseCase: sl<LookupPairingDeviceUseCase>(),
    ),
  );
  _registerSingletonIfAbsent<GpsBloc>(
    () => GpsBloc(
      getOverviewUseCase: sl<GetGpsOverviewUseCase>(),
      refreshTelemetryUseCase: sl<RefreshGpsTelemetryUseCase>(),
      saveGeofenceZoneUseCase: sl<SaveGeofenceZoneUseCase>(),
      createShareLinkUseCase: sl<CreateGpsShareLinkUseCase>(),
      revokeShareLinkUseCase: sl<RevokeGpsShareLinkUseCase>(),
    ),
  );
  _registerFactoryIfAbsent<DashcamBloc>(
    () => DashcamBloc(
      getStatusUseCase: sl<GetDashcamStatusUseCase>(),
      captureSnapshotUseCase: sl<CaptureDashcamSnapshotUseCase>(),
    ),
  );
  _registerFactoryIfAbsent<HomeBloc>(
    () => HomeBloc(
      getHomeCockpitUseCase: sl<GetHomeCockpitUseCase>(),
      refreshHomeGpsUseCase: sl<RefreshHomeGpsUseCase>(),
    ),
  );
  _registerFactoryIfAbsent<GlobalSearchBloc>(
    () => GlobalSearchBloc(
      getSearchCatalogUseCase: sl<GetGlobalSearchCatalogUseCase>(),
    ),
  );
  _registerFactoryIfAbsent<DriveClubBloc>(
    () => DriveClubBloc(
      getDriveClubLeaderboardUseCase: sl<GetDriveClubLeaderboardUseCase>(),
    ),
  );
}

Future<void> configureDependencies() async {
  ensureDependenciesRegistered();
}

/// The cart follows the session: signing in merges it into the account.
MallBloc _createMallBloc() {
  final bloc = MallBloc(
    getMallHomeDataUseCase: sl<GetMallHomeDataUseCase>(),
    trackMallShipmentUseCase: sl<TrackMallShipmentUseCase>(),
    cartUseCases: sl<MallCartUseCases>(),
  )..add(const InitMallEvent());
  void follow(AuthStatus status) {
    if (bloc.isClosed) return;
    if (status == AuthStatus.authenticated) {
      bloc.add(const MallSessionChangedEvent(isSignedIn: true));
    } else if (status == AuthStatus.unauthenticated) {
      bloc.add(const MallSessionChangedEvent(isSignedIn: false));
    }
  }

  final auth = sl<AuthBloc>();
  follow(auth.state.status);
  auth.stream.map((state) => state.status).distinct().listen(follow);
  return bloc;
}

/// Loads the profile now, again after a sign-in, and forgets it on sign-out.
ProfileBloc _createProfileBloc() {
  final bloc = ProfileBloc(
    getProfileUseCase: sl<GetProfileUseCase>(),
    updateProfileUseCase: sl<UpdateProfileUseCase>(),
    changePasswordUseCase: sl<ChangePasswordUseCase>(),
    getCustomerVouchersUseCase: sl<GetCustomerVouchersUseCase>(),
    getAddressesUseCase: sl<GetAddressesUseCase>(),
    getOrdersUseCase: sl<GetOrdersUseCase>(),
  )..add(const LoadProfileEvent());
  final auth = sl<AuthBloc>();
  var userId = auth.state.user?.id;
  auth.stream.listen((state) {
    final nextId = state.user?.id;
    if (bloc.isClosed || nextId == userId) return;
    userId = nextId;
    bloc.add(nextId == null ? const ResetProfileEvent() : const LoadProfileEvent());
  });
  return bloc;
}
