import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/errors/exceptions.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/core/utils/error_sanitizer.dart';
import 'package:nine_apps/features/accessories/data/datasources/accessories_data_source.dart';
import 'package:nine_apps/features/accessories/data/models/accessory_hub_model.dart';
import 'package:nine_apps/features/accessories/data/repositories/accessories_repository_impl.dart';
import 'package:nine_apps/features/accessories/domain/entities/accessory_hub_entity.dart';
import 'package:nine_apps/features/accessories/domain/usecases/get_accessory_hub_summary_usecase.dart';
import 'package:nine_apps/features/accessories/presentation/blocs/accessories_bloc.dart';
import 'package:nine_apps/features/accessories/presentation/blocs/accessories_event.dart';
import 'package:nine_apps/features/accessories/presentation/blocs/accessories_state.dart';
import 'package:nine_apps/features/accessories/presentation/screens/accessories_screen.dart';
import 'package:nine_apps/features/accessories/presentation/utils/accessory_formatters.dart';
import 'package:nine_apps/features/smart_lighting/data/datasources/led_ble_datasource.dart';
import 'package:nine_apps/features/smart_lighting/data/repositories/smart_lighting_repository_impl.dart';
import 'package:nine_apps/features/smart_lighting/domain/usecases/connect_led_device_usecase.dart';
import 'package:nine_apps/features/smart_lighting/domain/usecases/send_led_color_usecase.dart';
import 'package:nine_apps/features/smart_lighting/domain/usecases/smart_lamp_commands_usecases.dart';
import 'package:nine_apps/features/smart_lighting/presentation/blocs/smart_lighting_bloc.dart';

class _ThrowingAccessoriesDataSource implements IAccessoriesDataSource {
  static const _err = ServerException(
    message: 'DioException [connection error]: ECONNREFUSED 127.0.0.1:8080',
    statusCode: 500,
  );

  @override
  Future<AccessoryHubSummaryModel> getAccessoryHubSummary({String? vehicleId}) =>
      Future.error(_err);

  @override
  Future<List<String>> getPairingVehicles() => Future.error(_err);

  @override
  Future<PairedAccessoryItemEntity> lookupPairingDevice({
    required PairingDeviceKind kind,
    required String imei,
    required String vehicleName,
  }) =>
      Future.error(_err);
}

AccessoriesBloc _buildBloc(IAccessoriesDataSource source) => AccessoriesBloc(
      getAccessoryHubSummaryUseCase: GetAccessoryHubSummaryUseCase(
        AccessoriesRepositoryImpl(source),
      ),
    );

SmartLightingBloc _buildSmartLightingBloc() {
  final bleRepo = SmartLightingRepositoryImpl(SimulatedLedBleDataSourceImpl());
  return SmartLightingBloc(
    scanDevicesUseCase: ScanLedDevicesUseCase(bleRepo),
    connectDeviceUseCase: ConnectLedDeviceUseCase(bleRepo),
    sendPowerUseCase: SendLampPowerUseCase(bleRepo),
    sendColorUseCase: SendLedColorUseCase(bleRepo),
    sendModeUseCase: SendLampModeUseCase(bleRepo),
    sendRunningTextUseCase: SendRunningTextUseCase(bleRepo),
    sendSettingUseCase: SendLampSettingUseCase(bleRepo),
    repository: bleRepo,
  );
}

void main() {
  group('Accessories — Data layer (Model / DTO)', () {
    test('AccessoryHubSummaryModel.fromJson maps raw telemetry values', () {
      final model = AccessoryHubSummaryModel.fromJson({
        'vehicle_id': 'v1',
        'vehicle_name': 'Honda HR-V',
        'vehicle_plate': 'B 1999 NNE',
        'odometer_km': 14820,
        'led_count': 2,
        'gps_device': {
          'id': 'gps-01',
          'name': 'Nine GPS',
          'serial': '9F4A-99812',
          'battery_percent': 92,
          'quota_remaining_mb': 18.4,
          'is_online': true,
          'last_address': 'Jl. Mayjen Sungkono',
          'last_updated_at': '2026-12-10T10:00:00.000',
        },
        'maintenance_parts': [
          {'name': 'Oli Mesin', 'wear_ratio': 0.96, 'remaining_km': 180},
        ],
      });

      expect(model.odometerKm, 14820);
      expect(model.gpsDevice?.serial, '9F4A-99812');
      expect(model.gpsDevice?.lastUpdatedAt, DateTime(2026, 12, 10, 10));
      expect(model.dashcamDevice, isNull);
      expect(model.dashcamCount, 0);
      expect(model.totalDevicesCount, 3);
      expect(model.maintenanceParts.single.needsService, isTrue);
    });

    test('Demo data source passes the requested vehicleId through', () async {
      final summary = await AccessoriesDemoDataSource().getAccessoryHubSummary(vehicleId: 'pcx-02');
      expect(summary.vehicleId, 'pcx-02');
    });
  });

  group('Accessories — Presentation formatters', () {
    test('quota switches between MB and GB', () {
      expect(AccessoryFormatters.quota(18.4), '18.4 MB');
      expect(AccessoryFormatters.quota(1228.8), '1.2 GB');
    });

    test('kilometers uses Indonesian thousands separator', () {
      expect(AccessoryFormatters.kilometers(14820), '14.820 km');
    });

    test('lastUpdated renders relative Indonesian time', () {
      final now = DateTime(2026, 12, 10, 12);
      expect(
        AccessoryFormatters.lastUpdated(now.subtract(const Duration(seconds: 3)), now),
        'Diperbarui 3 dtk lalu',
      );
      expect(
        AccessoryFormatters.lastUpdated(now.subtract(const Duration(minutes: 5)), now),
        'Diperbarui 5 mnt lalu',
      );
    });
  });

  group('Accessories — BLoC & Repository', () {
    test('AccessoriesBloc loads summary and switches category filters', () async {
      final bloc = _buildBloc(AccessoriesDemoDataSource());

      bloc.add(const LoadAccessoriesHubEvent());
      await expectLater(
        bloc.stream,
        emitsThrough(predicate<AccessoriesState>((s) => s.status == AccessoriesStatus.loaded)),
      );

      final summary = bloc.state.summary!;
      expect(summary.vehicleName, 'Honda HR-V');
      expect(summary.gpsDevice?.name, 'Nine GPS');
      expect(summary.dashcamDevice?.name, 'Nine Dashcam 4K');
      expect(summary.maintenanceParts.length, 3);

      bloc.add(const SelectAccessoryCategoryEvent(AccessoryCategory.gps));
      await expectLater(
        bloc.stream,
        emitsThrough(predicate<AccessoriesState>((s) => s.selectedCategory == AccessoryCategory.gps)),
      );

      await bloc.close();
    });

    test('Repository turns technical errors into friendly Indonesian text', () async {
      final repo = AccessoriesRepositoryImpl(_ThrowingAccessoriesDataSource());
      final result = await repo.getAccessoryHubSummary();

      expect(result.isLeft, isTrue);
      final msg = result.fold((f) => f.message, (_) => '');
      expect(msg, isNotEmpty);
      expect(ErrorSanitizer.isTechnicalError(msg), isFalse);
    });
  });

  group('Accessories — Screen', () {
    testWidgets('renders without overflow on 360x640 and 390x844', (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final size in const [Size(360, 640), Size(390, 844)]) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;

        final accessoriesBloc = _buildBloc(AccessoriesDemoDataSource())
          ..add(const LoadAccessoriesHubEvent());
        final lightingBloc = _buildSmartLightingBloc();
        addTearDown(accessoriesBloc.close);
        addTearDown(lightingBloc.close);

        final errors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = errors.add;
        try {
          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: MultiBlocProvider(
                providers: [
                  BlocProvider.value(value: accessoriesBloc),
                  BlocProvider.value(value: lightingBloc),
                ],
                child: const AccessoriesScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();
        } finally {
          FlutterError.onError = prevOnError;
        }

        expect(find.text('Aksesoris Terpasang'), findsOneWidget);
        expect(find.text('Nine GPS'), findsOneWidget);
        expect(find.text('Nine Dashcam 4K'), findsOneWidget);
        expect(find.text('Total Odometer: 14.820 km'), findsOneWidget);
        expect(errors, isEmpty, reason: errors.map((e) => e.toString()).join('\n---\n'));
      }
    });
  });
}
