import '../../../../core/errors/exceptions.dart';
import '../models/home_models.dart';

abstract class IHomeDataSource {
  Future<HomeCockpitSummaryModel> fetchHomeCockpit({String? vehicleId});

  Future<HomeGpsSnapshotModel> refreshGpsSnapshot(String vehicleId);

  Future<GlobalSearchCatalogModel> fetchSearchCatalog();

  Future<DriveClubLeaderboardModel> fetchDriveClubLeaderboard();
}

/// Used outside the `dev` flavor until the IoT Gateway, loyalty and DriveClub
/// endpoints exist: never shows demo vehicles/points to real customers.
class HomeUnavailableDataSource implements IHomeDataSource {
  const HomeUnavailableDataSource();

  static const _message =
      'Kokpit kendaraan, pencarian, dan DriveClub segera hadir di Nine AutoSeries.';

  @override
  Future<HomeCockpitSummaryModel> fetchHomeCockpit({String? vehicleId}) =>
      Future.error(const FeatureUnavailableException(_message));

  @override
  Future<HomeGpsSnapshotModel> refreshGpsSnapshot(String vehicleId) =>
      Future.error(const FeatureUnavailableException(_message));

  @override
  Future<GlobalSearchCatalogModel> fetchSearchCatalog() =>
      Future.error(const FeatureUnavailableException(_message));

  @override
  Future<DriveClubLeaderboardModel> fetchDriveClubLeaderboard() =>
      Future.error(const FeatureUnavailableException(_message));
}

/// Deterministic local/demo data source (flavor `dev` only) until IoT Gateway & DriveClub backend
/// endpoints are deployed. Preserves the DTO contract so swapping to REST
/// requires zero changes in domain or presentation.
class HomeDemoDataSource implements IHomeDataSource {
  final DateTime Function() _now;

  HomeDemoDataSource({DateTime Function()? now}) : _now = now ?? DateTime.now;

  @override
  Future<HomeCockpitSummaryModel> fetchHomeCockpit({String? vehicleId}) async {
    final now = _now();
    final activeId = vehicleId ?? 'veh-hrv-1999';
    final gpsByVehicle = <String, Map<String, dynamic>>{
      'veh-hrv-1999': {
        'address': 'Jl. Mayjen Sungkono No. 89, Surabaya',
        'latitude': -7.2892,
        'longitude': 112.7124,
        'speed_kmh': 0,
        'is_parked': true,
        'last_updated_at': now.subtract(const Duration(seconds: 3)).toIso8601String(),
      },
      'veh-zenix-8888': {
        'address': 'Ruko Arcadia Daan Mogot, Tangerang',
        'latitude': -6.1568,
        'longitude': 106.7120,
        'speed_kmh': 42,
        'is_parked': false,
        'last_updated_at': now.subtract(const Duration(seconds: 8)).toIso8601String(),
      },
      'veh-pcx-3456': {
        'address': 'Jl. Jelambar Baru Raya, Jakarta Barat',
        'latitude': -6.1621,
        'longitude': 106.7842,
        'speed_kmh': 0,
        'is_parked': true,
        'last_updated_at': now.subtract(const Duration(seconds: 15)).toIso8601String(),
      },
    };

    return HomeCockpitSummaryModel.fromJson({
      'active_vehicle_id': activeId,
      'points_balance': 2450,
      'cart_item_count': 2,
      'vehicles': [
        {
          'id': 'veh-hrv-1999',
          'name': 'Honda HR-V',
          'plate_number': 'B 1999 NNE',
          'category': 'car',
          'odometer_km': 14820,
          'is_primary': true,
          'has_gps': true,
          'has_dashcam': true,
          'has_smart_led': true,
          'dashcam_uuid': 'NINE-CAM-4K-9902',
          'smart_led_mac': '38:3E:51:6F:DE:E6',
        },
        {
          'id': 'veh-zenix-8888',
          'name': 'Toyota Innova Zenix',
          'plate_number': 'B 8888 LIVE',
          'category': 'car',
          'odometer_km': 8450,
          'is_primary': false,
          'has_gps': true,
          'has_dashcam': true,
          'has_smart_led': false,
          'dashcam_uuid': 'NINE-CAM-4K-8810',
        },
        {
          'id': 'veh-pcx-3456',
          'name': 'Honda PCX 160',
          'plate_number': 'B 3456 NNE',
          'category': 'motorcycle',
          'odometer_km': 5120,
          'is_primary': false,
          'has_gps': false,
          'has_dashcam': false,
          'has_smart_led': false,
        },
      ],
      'gps_snapshot': gpsByVehicle[activeId] ?? gpsByVehicle['veh-hrv-1999']!,
      'dashcam_snapshot': {
        'is_rear_camera': false,
        'storage_used_gb': 86.4,
        'storage_total_gb': 128.0,
        'is_streaming': true,
        'resolution_label': '4K UHD',
      },
      'activities': [
        {
          'id': 'act-order-0987',
          'type': 'mall',
          'title': 'Order #TGR-0987',
          'subtitle': 'BiLED Matrix Pro 3.0" • Tiba hari ini pk 16:30 (J&T Express)',
          'status_label': 'Dalam Pengiriman',
        },
        {
          'id': 'act-spk-biled',
          'type': 'garage',
          'title': 'Instalasi BiLED Matrix',
          'subtitle': 'Rabu, 04 Nov 2026 • 10:00 WIB • Nine Garage Surabaya',
          'status_label': 'SPK Terbit',
        },
        {
          'id': 'act-ewarranty-01',
          'type': 'ewarranty',
          'title': 'E-Warranty Nine Auto Care',
          'subtitle': 'Garansi 24 Bulan • Aktif hingga Nov 2028',
          'status_label': 'Garansi Aktif',
        },
      ],
      'leaderboard_teaser': {
        'leader_initials': 'BS',
        'leader_name': 'Budi Santoso',
        'leader_vehicle': 'Honda CR-V',
        'leader_distance_km': 3420,
        'category_label': '#1 Mobil',
        'user_rank': 14,
        'reward_headline': 'Ayo Gaspol! 10 Besar Berhadiah Voucher Rp 500rb',
      },
    });
  }

  @override
  Future<HomeGpsSnapshotModel> refreshGpsSnapshot(String vehicleId) async {
    final now = _now();
    final isZenix = vehicleId == 'veh-zenix-8888';
    return HomeGpsSnapshotModel.fromJson({
      'address': isZenix
          ? 'Ruko Arcadia Daan Mogot, Tangerang'
          : 'Jl. Mayjen Sungkono No. 89, Surabaya',
      'latitude': isZenix ? -6.1568 : -7.2892,
      'longitude': isZenix ? 106.7120 : 112.7124,
      'speed_kmh': isZenix ? 38 : 0,
      'is_parked': !isZenix,
      'last_updated_at': now.toIso8601String(),
    });
  }

  @override
  Future<GlobalSearchCatalogModel> fetchSearchCatalog() async {
    return GlobalSearchCatalogModel.fromJson({
      'popular_queries': [
        'BiLED Matrix',
        'GPS Tracker',
        'Dashcam 4K',
        'Smart Lamp',
        'Garage Surabaya',
      ],
      'items': [
        {
          'id': 'sr-prod-q9',
          'title': 'Luminos Shooting Light Q9 Pro Dual Lens',
          'subtitle': 'Nine Mall Official • Stok Ready Jakarta & Surabaya',
          'scope': 'product',
          'badge_label': 'Produk Mall',
          'price': 1850000,
          'destination': 'mall',
        },
        {
          'id': 'sr-prod-biled',
          'title': 'BiLED Matrix Pro 3.0" Laser Projector',
          'subtitle': 'Nine Mall Official • Garansi 24 Bulan Resmi',
          'scope': 'product',
          'badge_label': 'Produk Mall',
          'price': 2450000,
          'destination': 'mall',
        },
        {
          'id': 'sr-prod-foglamp',
          'title': 'Luximos Foglamp PF2 Tri-Color 65W',
          'subtitle': 'Nine Mall Official • Plug & Play OEM',
          'scope': 'product',
          'badge_label': 'Produk Mall',
          'price': 1150000,
          'destination': 'mall',
        },
        {
          'id': 'sr-garage-daanmogot',
          'title': 'Nine Garage Arcadia Daan Mogot',
          'subtitle': 'Booking Bengkel • Pasang BiLED, Kelistrikan & Spooring',
          'scope': 'garage',
          'badge_label': 'Bengkel',
          'destination': 'garage',
        },
        {
          'id': 'sr-garage-surabaya',
          'title': 'Nine Garage Surabaya Barat',
          'subtitle': 'Booking Bengkel • Teknisi Tersertifikasi & E-SPK',
          'scope': 'garage',
          'badge_label': 'Bengkel',
          'destination': 'garage',
        },
        {
          'id': 'sr-garage-spk',
          'title': 'Lacak Tiket Booking & Digital SPK',
          'subtitle': 'Cek status antrean pit & jadwal instalasi bengkel',
          'scope': 'garage',
          'badge_label': 'E-SPK',
          'destination': 'ticket_lookup',
        },
        {
          'id': 'sr-iot-gps',
          'title': 'Nine GPS Tracker 4G Pro',
          'subtitle': 'Pelacakan realtime, geofence & riwayat rute harian',
          'scope': 'iot',
          'badge_label': 'Perangkat IoT',
          'destination': 'accessories',
        },
        {
          'id': 'sr-iot-dashcam',
          'title': 'Nine Dashcam 4K Dual-Channel',
          'subtitle': 'Live streaming, galeri MicroSD & sensor parkir',
          'scope': 'iot',
          'badge_label': 'Perangkat IoT',
          'destination': 'accessories',
        },
        {
          'id': 'sr-iot-led',
          'title': 'Smart Lamp BLE & Running Text Studio',
          'subtitle': 'Kontrol warna RGB, stoplamp strobo & teks berjalan',
          'scope': 'iot',
          'badge_label': 'Smart LED',
          'destination': 'smart_lamp_studio',
        },
      ],
    });
  }

  @override
  Future<DriveClubLeaderboardModel> fetchDriveClubLeaderboard() async {
    final now = _now();
    return DriveClubLeaderboardModel.fromJson({
      'season_name': 'Musim Q4 2026',
      'season_ends_at': now.add(const Duration(days: 10, hours: 6)).toIso8601String(),
      'top_three_reward': 'Voucher Rp 500rb',
      'top_three_bonus': '+ Servis Bengkel Gratis',
      'top_ten_reward': 'Voucher Rp 150rb',
      'top_ten_bonus': '+ Lencana Eksklusif',
      'mobil_entries': [
        {
          'rank': 1,
          'initials': 'BS',
          'name': 'Budi Santoso',
          'vehicle_name': 'Honda CR-V',
          'city': 'Surabaya',
          'distance_km': 3420,
        },
        {
          'rank': 2,
          'initials': 'RW',
          'name': 'Rendra Wijaya',
          'vehicle_name': 'Toyota Innova Zenix',
          'city': 'Jakarta',
          'distance_km': 3180,
        },
        {
          'rank': 3,
          'initials': 'DK',
          'name': 'Dimas Kusuma',
          'vehicle_name': 'Mitsubishi Pajero Sport',
          'city': 'Bandung',
          'distance_km': 2960,
        },
        {
          'rank': 4,
          'initials': 'FA',
          'name': 'Fajar Anugerah',
          'vehicle_name': 'Toyota Fortuner',
          'city': 'Tangerang',
          'distance_km': 2690,
        },
        {
          'rank': 5,
          'initials': 'HP',
          'name': 'Hendra Permana',
          'vehicle_name': 'Honda Civic RS',
          'city': 'Bekasi',
          'distance_km': 2410,
        },
        {
          'rank': 6,
          'initials': 'NS',
          'name': 'Nadia Syafira',
          'vehicle_name': 'Mazda CX-5',
          'city': 'Semarang',
          'distance_km': 2190,
        },
        {
          'rank': 7,
          'initials': 'AR',
          'name': 'Arif Rahman',
          'vehicle_name': 'Hyundai Ioniq 5',
          'city': 'Depok',
          'distance_km': 1980,
        },
        {
          'rank': 8,
          'initials': 'YS',
          'name': 'Yusuf Setiawan',
          'vehicle_name': 'Suzuki Jimny',
          'city': 'Yogyakarta',
          'distance_km': 1840,
        },
        {
          'rank': 9,
          'initials': 'KL',
          'name': 'Kevin Lie',
          'vehicle_name': 'Wuling BinguoEV',
          'city': 'Medan',
          'distance_km': 1710,
        },
        {
          'rank': 10,
          'initials': 'MR',
          'name': 'Maya Rosalina',
          'vehicle_name': 'Honda HR-V',
          'city': 'Bogor',
          'distance_km': 1590,
        },
      ],
      'motor_entries': [
        {
          'rank': 1,
          'initials': 'AG',
          'name': 'Agung Gunawan',
          'vehicle_name': 'Yamaha XMAX 250',
          'city': 'Bandung',
          'distance_km': 2890,
        },
        {
          'rank': 2,
          'initials': 'RP',
          'name': 'Rizky Pratama',
          'vehicle_name': 'Honda ADV 160',
          'city': 'Surabaya',
          'distance_km': 2640,
        },
        {
          'rank': 3,
          'initials': 'TW',
          'name': 'Taufik Wibowo',
          'vehicle_name': 'Vespa GTS 300',
          'city': 'Jakarta',
          'distance_km': 2410,
        },
        {
          'rank': 4,
          'initials': 'BN',
          'name': 'Bayu Nugroho',
          'vehicle_name': 'Yamaha NMAX Turbo',
          'city': 'Malang',
          'distance_km': 2150,
        },
        {
          'rank': 5,
          'initials': 'IL',
          'name': 'Ilham Saputra',
          'vehicle_name': 'Honda PCX 160',
          'city': 'Tangerang',
          'distance_km': 1940,
        },
        {
          'rank': 6,
          'initials': 'DP',
          'name': 'Deni Prasetyo',
          'vehicle_name': 'Kawasaki Ninja ZX-25R',
          'city': 'Semarang',
          'distance_km': 1760,
        },
        {
          'rank': 7,
          'initials': 'SH',
          'name': 'Siti Hapsari',
          'vehicle_name': 'Alva Cervo',
          'city': 'Jakarta',
          'distance_km': 1610,
        },
        {
          'rank': 8,
          'initials': 'RD',
          'name': 'Rama Darmawan',
          'vehicle_name': 'Honda Vario 160',
          'city': 'Bekasi',
          'distance_km': 1480,
        },
        {
          'rank': 9,
          'initials': 'EP',
          'name': 'Eko Purnomo',
          'vehicle_name': 'Yamaha Aerox 155',
          'city': 'Solo',
          'distance_km': 1370,
        },
        {
          'rank': 10,
          'initials': 'FH',
          'name': 'Farhan Hakim',
          'vehicle_name': 'Honda Stylo 160',
          'city': 'Bogor',
          'distance_km': 1290,
        },
      ],
      'current_user_mobil': {
        'rank': 14,
        'initials': 'AP',
        'name': 'Aditya Pratama',
        'vehicle_name': 'Honda HR-V',
        'city': 'Jakarta',
        'distance_km': 1240,
        'is_current_user': true,
      },
      'current_user_motor': {
        'rank': 18,
        'initials': 'AP',
        'name': 'Aditya Pratama',
        'vehicle_name': 'Honda PCX 160',
        'city': 'Jakarta',
        'distance_km': 820,
        'is_current_user': true,
      },
    });
  }
}
