import 'package:equatable/equatable.dart';

enum HomeHeroDevice { gps, dashcam, smartLed, empty }

enum HomeVehicleCategory { car, motorcycle }

enum HomeActivityType { mallOrder, garageBooking, eWarranty }

class HomeVehicleEntity extends Equatable {
  final String id;
  final String name;
  final String plateNumber;
  final HomeVehicleCategory category;
  final int odometerKm;
  final bool isPrimary;
  final bool hasGps;
  final bool hasDashcam;
  final bool hasSmartLed;
  final String? dashcamUuid;
  final String? smartLedMac;

  const HomeVehicleEntity({
    required this.id,
    required this.name,
    required this.plateNumber,
    required this.category,
    required this.odometerKm,
    this.isPrimary = false,
    this.hasGps = true,
    this.hasDashcam = true,
    this.hasSmartLed = true,
    this.dashcamUuid,
    this.smartLedMac,
  });

  bool get hasAnyAccessory => hasGps || hasDashcam || hasSmartLed;

  HomeHeroDevice get defaultHeroDevice {
    if (hasGps) return HomeHeroDevice.gps;
    if (hasDashcam) return HomeHeroDevice.dashcam;
    if (hasSmartLed) return HomeHeroDevice.smartLed;
    return HomeHeroDevice.empty;
  }

  @override
  List<Object?> get props => [
        id,
        name,
        plateNumber,
        category,
        odometerKm,
        isPrimary,
        hasGps,
        hasDashcam,
        hasSmartLed,
        dashcamUuid,
        smartLedMac,
      ];
}

class HomeGpsSnapshotEntity extends Equatable {
  final String address;
  final double latitude;
  final double longitude;
  final int speedKmh;
  final bool isParked;
  final DateTime lastUpdatedAt;

  const HomeGpsSnapshotEntity({
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.speedKmh,
    required this.isParked,
    required this.lastUpdatedAt,
  });

  @override
  List<Object?> get props => [
        address,
        latitude,
        longitude,
        speedKmh,
        isParked,
        lastUpdatedAt,
      ];
}

class HomeDashcamSnapshotEntity extends Equatable {
  final bool isRearCamera;
  final double storageUsedGb;
  final double storageTotalGb;
  final bool isStreaming;
  final String resolutionLabel;

  const HomeDashcamSnapshotEntity({
    required this.isRearCamera,
    required this.storageUsedGb,
    required this.storageTotalGb,
    required this.isStreaming,
    required this.resolutionLabel,
  });

  double get storageRatio =>
      storageTotalGb > 0 ? (storageUsedGb / storageTotalGb).clamp(0.0, 1.0) : 0.0;

  HomeDashcamSnapshotEntity copyWith({
    bool? isRearCamera,
    double? storageUsedGb,
    double? storageTotalGb,
    bool? isStreaming,
    String? resolutionLabel,
  }) {
    return HomeDashcamSnapshotEntity(
      isRearCamera: isRearCamera ?? this.isRearCamera,
      storageUsedGb: storageUsedGb ?? this.storageUsedGb,
      storageTotalGb: storageTotalGb ?? this.storageTotalGb,
      isStreaming: isStreaming ?? this.isStreaming,
      resolutionLabel: resolutionLabel ?? this.resolutionLabel,
    );
  }

  @override
  List<Object?> get props => [
        isRearCamera,
        storageUsedGb,
        storageTotalGb,
        isStreaming,
        resolutionLabel,
      ];
}

class HomeActivityItemEntity extends Equatable {
  final String id;
  final HomeActivityType type;
  final String title;
  final String subtitle;
  final String statusLabel;

  const HomeActivityItemEntity({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.statusLabel,
  });

  @override
  List<Object?> get props => [id, type, title, subtitle, statusLabel];
}

class HomeLeaderboardTeaserEntity extends Equatable {
  final String leaderInitials;
  final String leaderName;
  final String leaderVehicle;
  final int leaderDistanceKm;
  final String categoryLabel;
  final int userRank;
  final String rewardHeadline;

  const HomeLeaderboardTeaserEntity({
    required this.leaderInitials,
    required this.leaderName,
    required this.leaderVehicle,
    required this.leaderDistanceKm,
    required this.categoryLabel,
    required this.userRank,
    required this.rewardHeadline,
  });

  @override
  List<Object?> get props => [
        leaderInitials,
        leaderName,
        leaderVehicle,
        leaderDistanceKm,
        categoryLabel,
        userRank,
        rewardHeadline,
      ];
}

class HomeCockpitSummaryEntity extends Equatable {
  final List<HomeVehicleEntity> vehicles;
  final String activeVehicleId;
  final HomeGpsSnapshotEntity gpsSnapshot;
  final HomeDashcamSnapshotEntity dashcamSnapshot;
  final List<HomeActivityItemEntity> activities;
  final HomeLeaderboardTeaserEntity leaderboardTeaser;
  final int pointsBalance;
  final int cartItemCount;

  const HomeCockpitSummaryEntity({
    required this.vehicles,
    required this.activeVehicleId,
    required this.gpsSnapshot,
    required this.dashcamSnapshot,
    required this.activities,
    required this.leaderboardTeaser,
    required this.pointsBalance,
    required this.cartItemCount,
  });

  HomeCockpitSummaryEntity copyWith({
    HomeGpsSnapshotEntity? gpsSnapshot,
    HomeDashcamSnapshotEntity? dashcamSnapshot,
  }) {
    return HomeCockpitSummaryEntity(
      vehicles: vehicles,
      activeVehicleId: activeVehicleId,
      gpsSnapshot: gpsSnapshot ?? this.gpsSnapshot,
      dashcamSnapshot: dashcamSnapshot ?? this.dashcamSnapshot,
      activities: activities,
      leaderboardTeaser: leaderboardTeaser,
      pointsBalance: pointsBalance,
      cartItemCount: cartItemCount,
    );
  }

  HomeVehicleEntity? get activeVehicle {
    for (final v in vehicles) {
      if (v.id == activeVehicleId) return v;
    }
    return vehicles.isNotEmpty ? vehicles.first : null;
  }

  @override
  List<Object?> get props => [
        vehicles,
        activeVehicleId,
        gpsSnapshot,
        dashcamSnapshot,
        activities,
        leaderboardTeaser,
        pointsBalance,
        cartItemCount,
      ];
}
