import '../../domain/entities/driveclub_entity.dart';
import '../../domain/entities/global_search_entity.dart';
import '../../domain/entities/home_cockpit_entity.dart';

Map<String, dynamic> _asMap(Object? value) =>
    value is Map<String, dynamic> ? value : const {};

List<Map<String, dynamic>> _asMapList(Object? value) {
  if (value is! List) return const [];
  return value.whereType<Map<String, dynamic>>().toList();
}

int _asInt(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

double _asDouble(Object? value, [double fallback = 0.0]) {
  if (value is double) return value;
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

String _asString(Object? value, [String fallback = '']) =>
    value is String ? value : (value?.toString() ?? fallback);

bool _asBool(Object? value, [bool fallback = false]) =>
    value is bool ? value : fallback;

DateTime _asDateTime(Object? value, DateTime fallback) {
  if (value is DateTime) return value;
  if (value is String) return DateTime.tryParse(value) ?? fallback;
  return fallback;
}

class HomeVehicleModel {
  final String id;
  final String name;
  final String plateNumber;
  final String category;
  final int odometerKm;
  final bool isPrimary;
  final bool hasGps;
  final bool hasDashcam;
  final bool hasSmartLed;
  final String? dashcamUuid;
  final String? smartLedMac;

  const HomeVehicleModel({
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

  factory HomeVehicleModel.fromJson(Map<String, dynamic> json) {
    return HomeVehicleModel(
      id: _asString(json['id']),
      name: _asString(json['name']),
      plateNumber: _asString(json['plate_number']),
      category: _asString(json['category'], 'car'),
      odometerKm: _asInt(json['odometer_km']),
      isPrimary: _asBool(json['is_primary']),
      hasGps: _asBool(json['has_gps'], true),
      hasDashcam: _asBool(json['has_dashcam'], true),
      hasSmartLed: _asBool(json['has_smart_led'], true),
      dashcamUuid: json['dashcam_uuid'] as String?,
      smartLedMac: json['smart_led_mac'] as String?,
    );
  }

  HomeVehicleEntity toEntity() => HomeVehicleEntity(
        id: id,
        name: name,
        plateNumber: plateNumber,
        category: category == 'motorcycle'
            ? HomeVehicleCategory.motorcycle
            : HomeVehicleCategory.car,
        odometerKm: odometerKm,
        isPrimary: isPrimary,
        hasGps: hasGps,
        hasDashcam: hasDashcam,
        hasSmartLed: hasSmartLed,
        dashcamUuid: dashcamUuid,
        smartLedMac: smartLedMac,
      );
}

class HomeGpsSnapshotModel {
  final String address;
  final double latitude;
  final double longitude;
  final int speedKmh;
  final bool isParked;
  final DateTime lastUpdatedAt;

  const HomeGpsSnapshotModel({
    required this.address,
    required this.latitude,
    required this.longitude,
    required this.speedKmh,
    required this.isParked,
    required this.lastUpdatedAt,
  });

  factory HomeGpsSnapshotModel.fromJson(Map<String, dynamic> json) {
    return HomeGpsSnapshotModel(
      address: _asString(json['address']),
      latitude: _asDouble(json['latitude']),
      longitude: _asDouble(json['longitude']),
      speedKmh: _asInt(json['speed_kmh']),
      isParked: _asBool(json['is_parked'], true),
      lastUpdatedAt: _asDateTime(json['last_updated_at'], DateTime.now()),
    );
  }

  HomeGpsSnapshotEntity toEntity() => HomeGpsSnapshotEntity(
        address: address,
        latitude: latitude,
        longitude: longitude,
        speedKmh: speedKmh,
        isParked: isParked,
        lastUpdatedAt: lastUpdatedAt,
      );
}

class HomeDashcamSnapshotModel {
  final bool isRearCamera;
  final double storageUsedGb;
  final double storageTotalGb;
  final bool isStreaming;
  final String resolutionLabel;

  const HomeDashcamSnapshotModel({
    required this.isRearCamera,
    required this.storageUsedGb,
    required this.storageTotalGb,
    required this.isStreaming,
    required this.resolutionLabel,
  });

  factory HomeDashcamSnapshotModel.fromJson(Map<String, dynamic> json) {
    return HomeDashcamSnapshotModel(
      isRearCamera: _asBool(json['is_rear_camera']),
      storageUsedGb: _asDouble(json['storage_used_gb']),
      storageTotalGb: _asDouble(json['storage_total_gb'], 128),
      isStreaming: _asBool(json['is_streaming'], true),
      resolutionLabel: _asString(json['resolution_label'], '4K UHD'),
    );
  }

  HomeDashcamSnapshotEntity toEntity() => HomeDashcamSnapshotEntity(
        isRearCamera: isRearCamera,
        storageUsedGb: storageUsedGb,
        storageTotalGb: storageTotalGb,
        isStreaming: isStreaming,
        resolutionLabel: resolutionLabel,
      );
}

class HomeCockpitSummaryModel {
  final List<HomeVehicleModel> vehicles;
  final String activeVehicleId;
  final HomeGpsSnapshotModel gpsSnapshot;
  final HomeDashcamSnapshotModel dashcamSnapshot;
  final List<HomeActivityItemEntity> activities;
  final HomeLeaderboardTeaserEntity leaderboardTeaser;
  final int pointsBalance;
  final int cartItemCount;

  const HomeCockpitSummaryModel({
    required this.vehicles,
    required this.activeVehicleId,
    required this.gpsSnapshot,
    required this.dashcamSnapshot,
    required this.activities,
    required this.leaderboardTeaser,
    required this.pointsBalance,
    required this.cartItemCount,
  });

  factory HomeCockpitSummaryModel.fromJson(Map<String, dynamic> json) {
    final teaser = _asMap(json['leaderboard_teaser']);
    return HomeCockpitSummaryModel(
      vehicles: _asMapList(json['vehicles']).map(HomeVehicleModel.fromJson).toList(),
      activeVehicleId: _asString(json['active_vehicle_id']),
      gpsSnapshot: HomeGpsSnapshotModel.fromJson(_asMap(json['gps_snapshot'])),
      dashcamSnapshot: HomeDashcamSnapshotModel.fromJson(_asMap(json['dashcam_snapshot'])),
      activities: _asMapList(json['activities']).map(_parseActivity).toList(),
      leaderboardTeaser: HomeLeaderboardTeaserEntity(
        leaderInitials: _asString(teaser['leader_initials']),
        leaderName: _asString(teaser['leader_name']),
        leaderVehicle: _asString(teaser['leader_vehicle']),
        leaderDistanceKm: _asInt(teaser['leader_distance_km']),
        categoryLabel: _asString(teaser['category_label'], '#1 Mobil'),
        userRank: _asInt(teaser['user_rank'], 14),
        rewardHeadline: _asString(teaser['reward_headline']),
      ),
      pointsBalance: _asInt(json['points_balance']),
      cartItemCount: _asInt(json['cart_item_count']),
    );
  }

  static HomeActivityItemEntity _parseActivity(Map<String, dynamic> json) {
    final typeStr = _asString(json['type']);
    final HomeActivityType type;
    if (typeStr == 'garage') {
      type = HomeActivityType.garageBooking;
    } else if (typeStr == 'ewarranty') {
      type = HomeActivityType.eWarranty;
    } else {
      type = HomeActivityType.mallOrder;
    }
    return HomeActivityItemEntity(
      id: _asString(json['id']),
      type: type,
      title: _asString(json['title']),
      subtitle: _asString(json['subtitle']),
      statusLabel: _asString(json['status_label']),
    );
  }

  HomeCockpitSummaryEntity toEntity() => HomeCockpitSummaryEntity(
        vehicles: vehicles.map((v) => v.toEntity()).toList(),
        activeVehicleId: activeVehicleId,
        gpsSnapshot: gpsSnapshot.toEntity(),
        dashcamSnapshot: dashcamSnapshot.toEntity(),
        activities: activities,
        leaderboardTeaser: leaderboardTeaser,
        pointsBalance: pointsBalance,
        cartItemCount: cartItemCount,
      );
}

class GlobalSearchCatalogModel {
  final List<String> popularQueries;
  final List<SearchResultItemEntity> items;

  const GlobalSearchCatalogModel({
    required this.popularQueries,
    required this.items,
  });

  factory GlobalSearchCatalogModel.fromJson(Map<String, dynamic> json) {
    final rawPopular = json['popular_queries'];
    final popular = rawPopular is List
        ? rawPopular.map((e) => e.toString()).toList()
        : const <String>[];
    return GlobalSearchCatalogModel(
      popularQueries: popular,
      items: _asMapList(json['items']).map(_parseItem).toList(),
    );
  }

  static SearchResultItemEntity _parseItem(Map<String, dynamic> json) {
    final scopeStr = _asString(json['scope']);
    final SearchScope scope;
    if (scopeStr == 'garage') {
      scope = SearchScope.garage;
    } else if (scopeStr == 'iot') {
      scope = SearchScope.iot;
    } else {
      scope = SearchScope.product;
    }
    return SearchResultItemEntity(
      id: _asString(json['id']),
      title: _asString(json['title']),
      subtitle: _asString(json['subtitle']),
      scope: scope,
      badgeLabel: _asString(json['badge_label']),
      price: json['price'] != null ? _asInt(json['price']) : null,
      destination: _parseDestination(_asString(json['destination'])),
    );
  }

  static SearchDestination _parseDestination(String raw) => switch (raw) {
        'garage' => SearchDestination.garageBooking,
        'ticket_lookup' => SearchDestination.ticketLookup,
        'accessories' => SearchDestination.accessories,
        'smart_lamp_studio' => SearchDestination.smartLampStudio,
        _ => SearchDestination.mallCatalog,
      };

  GlobalSearchCatalogEntity toEntity() => GlobalSearchCatalogEntity(
        popularQueries: popularQueries,
        items: items,
      );
}

class DriveClubLeaderboardModel {
  final String seasonName;
  final DateTime seasonEndsAt;
  final String topThreeReward;
  final String topThreeBonus;
  final String topTenReward;
  final String topTenBonus;
  final List<DriveClubEntryEntity> mobilEntries;
  final List<DriveClubEntryEntity> motorEntries;
  final DriveClubEntryEntity currentUserMobil;
  final DriveClubEntryEntity currentUserMotor;

  const DriveClubLeaderboardModel({
    required this.seasonName,
    required this.seasonEndsAt,
    required this.topThreeReward,
    required this.topThreeBonus,
    required this.topTenReward,
    required this.topTenBonus,
    required this.mobilEntries,
    required this.motorEntries,
    required this.currentUserMobil,
    required this.currentUserMotor,
  });

  factory DriveClubLeaderboardModel.fromJson(Map<String, dynamic> json) {
    return DriveClubLeaderboardModel(
      seasonName: _asString(json['season_name']),
      seasonEndsAt: _asDateTime(
        json['season_ends_at'],
        DateTime.now().add(const Duration(days: 10)),
      ),
      topThreeReward: _asString(json['top_three_reward']),
      topThreeBonus: _asString(json['top_three_bonus']),
      topTenReward: _asString(json['top_ten_reward']),
      topTenBonus: _asString(json['top_ten_bonus']),
      mobilEntries: _asMapList(json['mobil_entries']).map(_parseEntry).toList(),
      motorEntries: _asMapList(json['motor_entries']).map(_parseEntry).toList(),
      currentUserMobil: _parseEntry(_asMap(json['current_user_mobil'])),
      currentUserMotor: _parseEntry(_asMap(json['current_user_motor'])),
    );
  }

  static DriveClubEntryEntity _parseEntry(Map<String, dynamic> json) {
    return DriveClubEntryEntity(
      rank: _asInt(json['rank']),
      initials: _asString(json['initials']),
      name: _asString(json['name']),
      vehicleName: _asString(json['vehicle_name']),
      city: _asString(json['city']),
      distanceKm: _asInt(json['distance_km']),
      isCurrentUser: _asBool(json['is_current_user']),
    );
  }

  DriveClubLeaderboardEntity toEntity() => DriveClubLeaderboardEntity(
        seasonName: seasonName,
        seasonEndsAt: seasonEndsAt,
        topThreeReward: topThreeReward,
        topThreeBonus: topThreeBonus,
        topTenReward: topTenReward,
        topTenBonus: topTenBonus,
        mobilEntries: mobilEntries,
        motorEntries: motorEntries,
        currentUserMobil: currentUserMobil,
        currentUserMotor: currentUserMotor,
      );
}
