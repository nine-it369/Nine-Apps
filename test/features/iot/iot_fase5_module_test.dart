import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/theme/app_theme.dart';
import 'package:nine_apps/features/accessories/data/datasources/accessories_data_source.dart';
import 'package:nine_apps/features/accessories/data/repositories/accessories_repository_impl.dart';
import 'package:nine_apps/features/accessories/domain/entities/accessory_hub_entity.dart';
import 'package:nine_apps/features/accessories/domain/usecases/get_accessory_hub_summary_usecase.dart';
import 'package:nine_apps/features/accessories/domain/usecases/pairing_usecases.dart';
import 'package:nine_apps/features/accessories/presentation/blocs/accessories_bloc.dart';
import 'package:nine_apps/features/accessories/presentation/blocs/accessories_event.dart';
import 'package:nine_apps/features/accessories/presentation/blocs/accessories_state.dart';
import 'package:nine_apps/features/accessories/presentation/blocs/pairing_bloc.dart';
import 'package:nine_apps/features/accessories/presentation/screens/accessories_screen.dart';
import 'package:nine_apps/features/accessories/presentation/screens/pairing_stepper_screen.dart';
import 'package:nine_apps/features/dashcam/data/datasources/dashcam_data_source.dart';
import 'package:nine_apps/features/dashcam/data/repositories/dashcam_repository_impl.dart';
import 'package:nine_apps/features/dashcam/domain/entities/dashcam_entities.dart';
import 'package:nine_apps/features/dashcam/domain/usecases/dashcam_usecases.dart';
import 'package:nine_apps/features/dashcam/presentation/blocs/dashcam_bloc.dart';
import 'package:nine_apps/features/dashcam/presentation/screens/dashcam_detail_screen.dart';
import 'package:nine_apps/features/gps/data/datasources/gps_data_source.dart';
import 'package:nine_apps/features/gps/data/repositories/gps_repository_impl.dart';
import 'package:nine_apps/features/gps/domain/entities/gps_entities.dart';
import 'package:nine_apps/features/gps/domain/usecases/gps_usecases.dart';
import 'package:nine_apps/features/gps/presentation/blocs/gps_bloc.dart';
import 'package:nine_apps/features/gps/presentation/screens/geofence_screen.dart';
import 'package:nine_apps/features/gps/presentation/screens/gps_detail_screen.dart';
import 'package:nine_apps/features/gps/presentation/screens/gps_playback_screen.dart';
import 'package:nine_apps/features/smart_lighting/data/datasources/led_ble_datasource.dart';
import 'package:nine_apps/features/smart_lighting/data/repositories/smart_lighting_repository_impl.dart';
import 'package:nine_apps/features/smart_lighting/domain/usecases/connect_led_device_usecase.dart';
import 'package:nine_apps/features/smart_lighting/domain/usecases/send_led_color_usecase.dart';
import 'package:nine_apps/features/smart_lighting/domain/usecases/smart_lamp_commands_usecases.dart';
import 'package:nine_apps/features/smart_lighting/presentation/blocs/smart_lighting_bloc.dart';
import '../../support/load_fonts.dart';

GpsBloc _createGpsBloc({bool unavailable = false}) {
  final repo = GpsRepositoryImpl(
    unavailable ? const GpsUnavailableDataSource() : GpsDemoDataSource(),
  );
  return GpsBloc(
    getOverviewUseCase: GetGpsOverviewUseCase(repo),
    refreshTelemetryUseCase: RefreshGpsTelemetryUseCase(repo),
    saveGeofenceZoneUseCase: SaveGeofenceZoneUseCase(repo),
    createShareLinkUseCase: CreateGpsShareLinkUseCase(repo),
    revokeShareLinkUseCase: RevokeGpsShareLinkUseCase(repo),
  );
}

DashcamBloc _createDashcamBloc({bool unavailable = false}) {
  final repo = DashcamRepositoryImpl(
    unavailable
        ? const DashcamUnavailableDataSource()
        : DashcamDemoDataSource(),
  );
  return DashcamBloc(
    getStatusUseCase: GetDashcamStatusUseCase(repo),
    captureSnapshotUseCase: CaptureDashcamSnapshotUseCase(repo),
  );
}

AccessoriesBloc _createAccessoriesBloc({bool unavailable = false}) {
  final repo = AccessoriesRepositoryImpl(
    unavailable
        ? const AccessoriesUnavailableDataSource()
        : AccessoriesDemoDataSource(),
  );
  return AccessoriesBloc(
    getAccessoryHubSummaryUseCase: GetAccessoryHubSummaryUseCase(repo),
  );
}

PairingBloc _createPairingBloc({bool unavailable = false}) {
  final repo = AccessoriesRepositoryImpl(
    unavailable
        ? const AccessoriesUnavailableDataSource()
        : AccessoriesDemoDataSource(),
  );
  return PairingBloc(
    getPairingVehiclesUseCase: GetPairingVehiclesUseCase(repo),
    lookupPairingDeviceUseCase: LookupPairingDeviceUseCase(repo),
  );
}

SmartLightingBloc _createSmartLightingBloc() {
  final repo = SmartLightingRepositoryImpl(SimulatedLedBleDataSourceImpl());
  return SmartLightingBloc(
    scanDevicesUseCase: ScanLedDevicesUseCase(repo),
    connectDeviceUseCase: ConnectLedDeviceUseCase(repo),
    sendPowerUseCase: SendLampPowerUseCase(repo),
    sendColorUseCase: SendLedColorUseCase(repo),
    sendModeUseCase: SendLampModeUseCase(repo),
    sendRunningTextUseCase: SendRunningTextUseCase(repo),
    sendSettingUseCase: SendLampSettingUseCase(repo),
    repository: repo,
  );
}

void main() {
  setUpAll(loadAppFonts);

  group('Fase 5 — Non-Dev Unavailable DataSource Gating (Zero Fake Prod Data)', () {
    test('Accessories, Pairing, GPS, and Dashcam unavailable data sources return Left(Failure)', () async {
      const accRepo =
          AccessoriesRepositoryImpl(AccessoriesUnavailableDataSource());
      const gpsRepo = GpsRepositoryImpl(GpsUnavailableDataSource());
      const dashRepo = DashcamRepositoryImpl(DashcamUnavailableDataSource());

      expect((await accRepo.getAccessoryHubSummary()).isLeft, isTrue);
      expect((await accRepo.getPairingVehicles()).isLeft, isTrue);
      expect(
        (await accRepo.lookupPairingDevice(
          kind: PairingDeviceKind.gps,
          imei: '9F4A-99812',
          vehicleName: 'Honda HR-V',
        ))
            .isLeft,
        isTrue,
      );
      expect((await gpsRepo.getGpsOverview()).isLeft, isTrue);
      expect((await gpsRepo.refreshTelemetry()).isLeft, isTrue);
      expect(
        (await gpsRepo.createShareLink(GpsShareDuration.oneHour)).isLeft,
        isTrue,
      );
      expect((await gpsRepo.revokeShareLink('tok')).isLeft, isTrue);
      expect((await dashRepo.getDashcamStatus()).isLeft, isTrue);
      expect(
        (await dashRepo.captureSnapshot(DashcamCameraAngle.front)).isLeft,
        isTrue,
      );
    });
  });

  group('Fase 5 — AccessoriesBloc, GpsBloc, DashcamBloc & PairingBloc', () {
    test('AccessoriesBloc loads hub summary and registers newly paired device', () async {
      final bloc = _createAccessoriesBloc();
      addTearDown(bloc.close);

      bloc.add(const LoadAccessoriesHubEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(bloc.state.status, AccessoriesStatus.loaded);
      expect(bloc.state.summary?.gpsCount, 1);

      bloc.add(
        const RegisterPairedAccessoryEvent(
          PairedAccessoryItemEntity(
            id: 'paired-1',
            kind: PairingDeviceKind.gps,
            name: 'Nine GPS 4G Tracker',
            imeiOrSerial: '9F4A-12345',
            vehicleName: 'Honda HR-V',
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.summary?.gpsCount, 2);
      expect(bloc.state.summary?.extraPairedDevices.length, 1);
    });

    test('GpsBloc manages telemetry, geofence polygon editing, playback, and share links', () async {
      final bloc = _createGpsBloc();
      addTearDown(bloc.close);

      bloc.add(const LoadGpsOverviewEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(bloc.state.status, GpsLoadStatus.loaded);
      expect(bloc.state.telemetry?.speedKmh, 42);
      expect(bloc.state.zones.length, 1);

      // Layer, refresh & battery mode
      bloc
        ..add(const ToggleGpsSatelliteLayerEvent())
        ..add(const ChangeGpsBatteryModeEvent(GpsBatteryMode.powerSaver))
        ..add(const RefreshGpsLocationEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.isSatelliteLayer, isTrue);

      // Geofence editing: clear -> add 3 points -> undo -> preset -> save -> toggle rule -> delete
      bloc
        ..add(const ClearGeofencePointsEvent())
        ..add(const AddGeofencePointEvent(GeofencePointEntity(x: 0.2, y: 0.2)))
        ..add(const AddGeofencePointEvent(GeofencePointEntity(x: 0.8, y: 0.2)))
        ..add(const UndoGeofencePointEvent())
        ..add(const ApplyGeofencePresetShapeEvent(isLShape: true))
        ..add(const SelectGeofenceCategoryEvent(GeofenceCategory.school));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.draftPolygon.length, 6);
      expect(bloc.state.filteredLandmarks.length, 1);

      bloc.add(const SaveGeofenceAreaEvent(name: 'Area Sekolah'));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.zones.length, 2);
      final savedId = bloc.state.zones.last.id;

      bloc
        ..add(ToggleGeofenceRuleEvent(zoneId: savedId, notifyOnEnter: false))
        ..add(DeleteGeofenceZoneEvent(savedId));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.zones.length, 1);

      // Playback controls
      bloc
        ..add(const SelectPlaybackTripEvent(1))
        ..add(const ScrubPlaybackProgressEvent(0.5))
        ..add(const TogglePlaybackPlayEvent())
        ..add(const CyclePlaybackSpeedEvent())
        ..add(const CyclePlaybackSpeedEvent())
        ..add(const ResetPlaybackEvent());
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.playbackSpeed, 4);
      expect(bloc.state.playbackProgress, 0);
      expect(bloc.state.isPlayingPlayback, isFalse);

      // Share link create & revoke
      bloc.add(const CreateShareLocationEvent(GpsShareDuration.sixHours));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.activeShareLink?.duration, GpsShareDuration.sixHours);

      bloc.add(const RevokeShareLocationEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.activeShareLink, isNull);
    });

    test('DashcamBloc switches angles, captures snapshots, filters clips, and updates privacy', () async {
      final bloc = _createDashcamBloc();
      addTearDown(bloc.close);

      bloc.add(const LoadDashcamEvent());
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.status, DashcamLoadStatus.loaded);
      expect(bloc.state.filteredClips.length, 4);

      bloc
        ..add(const ToggleDashcamLiveStreamEvent())
        ..add(const SwitchDashcamCameraAngleEvent())
        ..add(const CaptureDashcamSnapshotEvent())
        ..add(const UpdateDashcamPrivacyEvent(audioMuted: true, gpsStampHidden: true));
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(bloc.state.isStreaming, isFalse);
      expect(bloc.state.activeAngle, DashcamCameraAngle.rear);
      expect(bloc.state.device?.clips.length, 5);
      expect(bloc.state.device?.privacyAudioMuted, isTrue);

      bloc.add(const FilterDashcamClipsEvent(DashcamClipCategory.screenshot));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.filteredClips.length, 2);
    });

    test('PairingBloc validates IMEI, toggles torch, selects vehicle, and detects device', () async {
      final bloc = _createPairingBloc()..add(const LoadPairingOptionsEvent());
      addTearDown(bloc.close);
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(bloc.state.status, PairingLoadStatus.loaded);
      expect(bloc.state.availableVehicles.length, 2);

      bloc
        ..add(const SelectPairingKindEvent(PairingDeviceKind.dashcam))
        ..add(const TogglePairingTorchEvent())
        ..add(
          const SelectPairingVehicleEvent('Toyota Innova Zenix • L 1888 NINE'),
        )
        ..add(const LookupPairingImeiEvent('123'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.isTorchOn, isTrue);
      expect(bloc.state.detectedDevice, isNull);
      expect(bloc.state.errorMessage, isNotNull);

      bloc.add(const LookupPairingImeiEvent('4C-990299'));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      expect(bloc.state.detectedDevice?.name, 'Nine Dashcam 4K Dual');
      expect(bloc.state.detectedDevice?.imeiOrSerial, '4C-990299');
    });
  });

  group('Fase 5 — All IoT Screens Responsiveness & Modal Tests', () {
    for (final viewport in const [
      Size(360, 640),
      Size(390, 844),
      Size(768, 1024),
    ]) {
      testWidgets(
        'Accessories, GPS Detail, Geofence, Playback, Dashcam, and Pairing render with 0 overflow at ${viewport.width.toInt()}x${viewport.height.toInt()}',
        (tester) async {
          tester.view.physicalSize = viewport;
          tester.view.devicePixelRatio = 1;
          addTearDown(() {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
          });

          final accBloc = _createAccessoriesBloc()
            ..add(const LoadAccessoriesHubEvent());
          final ledBloc = _createSmartLightingBloc();
          final gpsBloc = _createGpsBloc()..add(const LoadGpsOverviewEvent());
          final dashBloc = _createDashcamBloc()..add(const LoadDashcamEvent());
          final pairingBloc = _createPairingBloc()
            ..add(const LoadPairingOptionsEvent());

          addTearDown(accBloc.close);
          addTearDown(ledBloc.close);
          addTearDown(gpsBloc.close);
          addTearDown(dashBloc.close);
          addTearDown(pairingBloc.close);

          Widget wrap(Widget child) => MultiBlocProvider(
                providers: [
                  BlocProvider.value(value: accBloc),
                  BlocProvider.value(value: ledBloc),
                  BlocProvider.value(value: gpsBloc),
                  BlocProvider.value(value: dashBloc),
                  BlocProvider.value(value: pairingBloc),
                ],
                child: MaterialApp(theme: AppTheme.lightTheme, home: child),
              );

          // 1. AccessoriesScreen
          await tester.pumpWidget(wrap(const AccessoriesScreen()));
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('Aksesoris Terpasang'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 2. GpsDetailScreen
          await tester.pumpWidget(wrap(const GpsDetailScreen()));
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('AKSI CEPAT GPS'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 3. GeofenceScreen
          await tester.pumpWidget(wrap(const GeofenceScreen()));
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('TEMPLATE CEPAT AREA'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 4. GpsPlaybackScreen
          await tester.pumpWidget(wrap(const GpsPlaybackScreen()));
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('Rute Playback'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 5. DashcamDetailScreen
          await tester.pumpWidget(wrap(const DashcamDetailScreen()));
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('Penyimpanan MicroSD'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // 6. PairingStepperScreen
          await tester.pumpWidget(wrap(const PairingStepperScreen()));
          await tester.pump(const Duration(milliseconds: 100));
          expect(find.text('Tautkan Perangkat IoT'), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('IoT Modals (Quota, Battery, Share Location, Geofence Rules, Dashcam Privacy & Clip Player, Pairing Detected) open cleanly', (tester) async {
      tester.view.physicalSize = const Size(420, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final gpsBloc = _createGpsBloc()..add(const LoadGpsOverviewEvent());
      final dashBloc = _createDashcamBloc()..add(const LoadDashcamEvent());
      final pairingBloc = _createPairingBloc()
        ..add(const LoadPairingOptionsEvent());
      addTearDown(gpsBloc.close);
      addTearDown(dashBloc.close);
      addTearDown(pairingBloc.close);

      Future<void> settleSheet() async {
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
      }

      // 1. GPS Detail -> Share Location Modal -> Select 6 Jam -> Create -> Reopen Active QR -> Revoke
      await tester.pumpWidget(
        BlocProvider.value(
          value: gpsBloc,
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const GpsDetailScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tap(find.byIcon(TablerIcons.share));
      await settleSheet();
      expect(find.text('Bagikan Lokasi GPS'), findsOneWidget);
      await tester.tap(find.text('6 Jam'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Buat Tautan & QR Lokasi'));
      await settleSheet();
      expect(gpsBloc.state.activeShareLink?.duration, GpsShareDuration.sixHours);

      // Reopen Share Location -> Active QR + Revoke button
      await tester.tap(find.byIcon(TablerIcons.share));
      await settleSheet();
      expect(find.text('Tautan Lokasi Aktif'), findsOneWidget);
      await tester.tap(find.text('Cabut Akses Lokasi'));
      await settleSheet();
      expect(gpsBloc.state.activeShareLink, isNull);

      // GPS Detail -> SIM Quota Modal & Battery Modal
      await tester.tap(find.text('Kuota SIM 4G'));
      await settleSheet();
      expect(find.text('Kuota SIM Nine GPS 4G'), findsOneWidget);
      await tester.tapAt(const Offset(10, 10));
      await settleSheet();

      await tester.tap(find.text('Nine GPS 4G'));
      await settleSheet();
      expect(find.text('Daya & Baterai Nine GPS 4G'), findsOneWidget);

      // 2. Geofence -> Daftar Area & Aturan Notifikasi modal
      await tester.pumpWidget(
        BlocProvider.value(
          value: gpsBloc,
          child: MaterialApp(
            key: const ValueKey('geofence-app'),
            theme: AppTheme.lightTheme,
            home: const GeofenceScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tap(find.text('Daftar Area (1)'));
      await settleSheet();
      expect(find.text('Daftar Area & Aturan Notifikasi'), findsOneWidget);
      await tester.tap(find.text('Notifikasi Masuk Area'));
      await tester.pump(const Duration(milliseconds: 150));
      expect(gpsBloc.state.zones.first.notifyOnEnter, isFalse);

      // 3. Dashcam Detail -> Privacy Modal & Clip Player Modal
      await tester.pumpWidget(
        BlocProvider.value(
          value: dashBloc,
          child: MaterialApp(
            key: const ValueKey('dashcam-app'),
            theme: AppTheme.lightTheme,
            home: const DashcamDetailScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tap(find.byIcon(TablerIcons.shield_lock));
      await settleSheet();
      expect(find.text('Privasi & Mode Parkir Dashcam'), findsOneWidget);
      await tester.tap(find.text('Bisukan Mikrofon Kabin'));
      await tester.pump(const Duration(milliseconds: 200));
      expect(dashBloc.state.device?.privacyAudioMuted, isTrue);
      await tester.tapAt(const Offset(10, 10));
      await settleSheet();

      await tester.tap(find.text('Snapshot Tol Satelit'));
      await settleSheet();
      expect(find.text('Tampilkan Layar Penuh'), findsOneWidget);

      // 4. Pairing Stepper -> Galeri QR -> Perangkat Terdeteksi modal
      await tester.pumpWidget(
        BlocProvider.value(
          value: pairingBloc,
          child: MaterialApp(
            key: const ValueKey('pairing-app'),
            theme: AppTheme.lightTheme,
            home: const PairingStepperScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 120));
      await tester.tap(find.text('Galeri QR'));
      await settleSheet();
      expect(find.text('Perangkat Terdeteksi'), findsOneWidget);
      expect(find.text('Simpan ke Aksesoris'), findsOneWidget);
    });

    testWidgets('Interactive controls & unavailable error states cover GPS, Dashcam, Accessories, and Pairing branches', (tester) async {
      tester.view.physicalSize = const Size(420, 1100);
      tester.view.devicePixelRatio = 1;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      // 1. Unavailable error states (staging/prod gating)
      final unavailGps = _createGpsBloc(unavailable: true)
        ..add(const LoadGpsOverviewEvent());
      final unavailDash = _createDashcamBloc(unavailable: true)
        ..add(const LoadDashcamEvent());
      final unavailAcc = _createAccessoriesBloc(unavailable: true)
        ..add(const LoadAccessoriesHubEvent());
      final unavailPairing = _createPairingBloc(unavailable: true)
        ..add(const LoadPairingOptionsEvent());
      final ledBloc = _createSmartLightingBloc();
      addTearDown(unavailGps.close);
      addTearDown(unavailDash.close);
      addTearDown(unavailAcc.close);
      addTearDown(unavailPairing.close);
      addTearDown(ledBloc.close);

      await tester.pumpWidget(
        BlocProvider.value(
          value: unavailGps,
          child: MaterialApp(
            key: const ValueKey('unavail-gps'),
            theme: AppTheme.lightTheme,
            home: const GpsDetailScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('GPS Belum Tersedia'), findsOneWidget);

      await tester.pumpWidget(
        BlocProvider.value(
          value: unavailDash,
          child: MaterialApp(
            key: const ValueKey('unavail-dash'),
            theme: AppTheme.lightTheme,
            home: const DashcamDetailScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Dashcam Belum Tersedia'), findsOneWidget);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: unavailAcc),
            BlocProvider.value(value: ledBloc),
          ],
          child: MaterialApp(
            key: const ValueKey('unavail-acc'),
            theme: AppTheme.lightTheme,
            home: const AccessoriesScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Gagal Memuat Aksesoris'), findsOneWidget);

      await tester.pumpWidget(
        BlocProvider.value(
          value: unavailPairing,
          child: MaterialApp(
            key: const ValueKey('unavail-pairing'),
            theme: AppTheme.lightTheme,
            home: const PairingStepperScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Tautkan Perangkat Belum Tersedia'), findsOneWidget);

      // 2. Accessories extra paired devices & category filter chips
      final accBloc = _createAccessoriesBloc()
        ..add(const LoadAccessoriesHubEvent());
      addTearDown(accBloc.close);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider.value(value: accBloc),
            BlocProvider.value(value: ledBloc),
          ],
          child: MaterialApp(
            key: const ValueKey('acc-extra'),
            theme: AppTheme.lightTheme,
            home: const AccessoriesScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      accBloc.add(
        const RegisterPairedAccessoryEvent(
          PairedAccessoryItemEntity(
            id: 'extra-1',
            kind: PairingDeviceKind.dashcam,
            name: 'Nine Dashcam Rear',
            imeiOrSerial: 'DC-8821',
            vehicleName: 'Honda HR-V',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Nine Dashcam Rear'), findsOneWidget);
      await tester.tap(find.text('Kamera 4K (2)'));
      await tester.pump(const Duration(milliseconds: 100));

      // 3. Dashcam interactive camera switch, snapshot, filter, fullscreen
      final dashBloc = _createDashcamBloc()..add(const LoadDashcamEvent());
      addTearDown(dashBloc.close);
      await tester.pumpWidget(
        BlocProvider.value(
          value: dashBloc,
          child: MaterialApp(
            key: const ValueKey('dash-interact'),
            theme: AppTheme.lightTheme,
            home: const DashcamDetailScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Depan'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Belakang'), findsOneWidget);
      await tester.tap(find.byIcon(TablerIcons.camera));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Darurat'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byIcon(TablerIcons.maximize));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.byType(InteractiveViewer), findsOneWidget);

      // 4. Geofence & Playback interactive taps
      final gpsBloc = _createGpsBloc()..add(const LoadGpsOverviewEvent());
      addTearDown(gpsBloc.close);
      await tester.pumpWidget(
        BlocProvider.value(
          value: gpsBloc,
          child: MaterialApp(
            key: const ValueKey('geo-interact'),
            theme: AppTheme.lightTheme,
            home: const GeofenceScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Sekolah'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('SMA Negeri 5 Surabaya'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Persegi'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Simpan Area'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(gpsBloc.state.zones.length, 2);

      await tester.pumpWidget(
        BlocProvider.value(
          value: gpsBloc,
          child: MaterialApp(
            key: const ValueKey('play-interact'),
            theme: AppTheme.lightTheme,
            home: const GpsPlaybackScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('1x'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('2x'), findsOneWidget);
      await tester.tap(find.byIcon(TablerIcons.rotate_clockwise));
      await tester.pump(const Duration(milliseconds: 100));

      // 5. Pairing manual IMEI & torch
      final pairingBloc = _createPairingBloc()
        ..add(const LoadPairingOptionsEvent());
      addTearDown(pairingBloc.close);
      await tester.pumpWidget(
        BlocProvider.value(
          value: pairingBloc,
          child: MaterialApp(
            key: const ValueKey('pair-interact'),
            theme: AppTheme.lightTheme,
            home: const PairingStepperScreen(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Senter'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Senter ON'), findsOneWidget);
      await tester.tap(find.text('Dashcam 4K'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Toyota Innova Zenix • L 1888 NINE'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('Deteksi & Tautkan Perangkat'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(pairingBloc.state.errorMessage, isNotNull);
    });
  });
}
