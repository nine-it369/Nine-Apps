import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/dashcam_entities.dart';

abstract class IDashcamDataSource {
  Future<DashcamStatusEntity> getDashcamStatus();
  Future<DashcamClipEntity> captureSnapshot(DashcamCameraAngle angle);
}

/// Active in `staging`/`prod` until live Dashcam RTSP/Cloud gateway is deployed.
class DashcamUnavailableDataSource implements IDashcamDataSource {
  const DashcamUnavailableDataSource();

  static const _unavailableMessage =
      'Layanan Dashcam 4K Cloud sedang dalam persiapan integrasi backend.';

  @override
  Future<DashcamStatusEntity> getDashcamStatus() =>
      Future.error(const FeatureUnavailableException(_unavailableMessage));

  @override
  Future<DashcamClipEntity> captureSnapshot(DashcamCameraAngle angle) =>
      Future.error(const FeatureUnavailableException(_unavailableMessage));
}

/// Dev-only demo data source matching Q4 Planning Dashcam Detail prototype.
class DashcamDemoDataSource implements IDashcamDataSource {
  final DateTime Function() _now;

  DashcamDemoDataSource({DateTime Function()? now})
      : _now = now ?? DateTime.now;

  static const List<DashcamClipEntity> _initialClips = [
    DashcamClipEntity(
      id: 'clip-1',
      title: 'Snapshot Tol Satelit',
      category: DashcamClipCategory.screenshot,
      timestampLabel: 'Hari Ini • 08:12 WIB',
      durationLabel: 'Foto 4K',
      thumbnailAsset: 'assets/images/dashcam_car_stream.jpg',
      sizeMb: 4.2,
    ),
    DashcamClipEntity(
      id: 'clip-2',
      title: 'Sensor G — Rem Mendadak',
      category: DashcamClipCategory.emergency,
      timestampLabel: 'Hari Ini • 07:58 WIB',
      durationLabel: '00:45',
      thumbnailAsset: 'assets/images/dashcam_car_stream.jpg',
      sizeMb: 68.5,
    ),
    DashcamClipEntity(
      id: 'clip-3',
      title: 'Mode Parkir — Basement Mall',
      category: DashcamClipCategory.parking,
      timestampLabel: 'Kemarin • 19:20 WIB',
      durationLabel: '01:00',
      thumbnailAsset: 'assets/images/dashcam_car_stream.jpg',
      sizeMb: 52,
      cameraAngle: DashcamCameraAngle.rear,
    ),
    DashcamClipEntity(
      id: 'clip-4',
      title: 'Perjalanan Darmo Permai',
      category: DashcamClipCategory.trip,
      timestampLabel: 'Kemarin • 16:40 WIB',
      durationLabel: '03:00',
      thumbnailAsset: 'assets/images/dashcam_car_stream.jpg',
      sizeMb: 194,
    ),
  ];

  @override
  Future<DashcamStatusEntity> getDashcamStatus() async {
    return const DashcamStatusEntity(
      deviceId: 'dashcam-01',
      deviceName: 'Nine Dashcam 4K',
      serial: '4C-9902',
      vehicleName: 'Honda HR-V',
      isOnline: true,
      batteryPercent: 85,
      storageUsedGb: 86.4,
      storageTotalGb: 128,
      quotaRemainingMb: 1228.8,
      quotaTotalMb: 2048,
      clips: _initialClips,
    );
  }

  @override
  Future<DashcamClipEntity> captureSnapshot(DashcamCameraAngle angle) async {
    final now = _now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final angleLabel = angle == DashcamCameraAngle.front ? 'Depan' : 'Belakang';
    return DashcamClipEntity(
      id: 'snap-${now.millisecondsSinceEpoch}',
      title: 'Snapshot Kamera $angleLabel',
      category: DashcamClipCategory.screenshot,
      timestampLabel: 'Baru Saja • $hh:$mm WIB',
      durationLabel: 'Foto 4K',
      thumbnailAsset: 'assets/images/dashcam_car_stream.jpg',
      sizeMb: 3.8,
      cameraAngle: angle,
    );
  }
}
