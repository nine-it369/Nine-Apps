import 'package:equatable/equatable.dart';

enum DriveClubCategory { mobil, motor }

class DriveClubEntryEntity extends Equatable {
  final int rank;
  final String initials;
  final String name;
  final String vehicleName;
  final String city;
  final int distanceKm;
  final bool isCurrentUser;

  const DriveClubEntryEntity({
    required this.rank,
    required this.initials,
    required this.name,
    required this.vehicleName,
    required this.city,
    required this.distanceKm,
    this.isCurrentUser = false,
  });

  @override
  List<Object?> get props => [
        rank,
        initials,
        name,
        vehicleName,
        city,
        distanceKm,
        isCurrentUser,
      ];
}

class DriveClubLeaderboardEntity extends Equatable {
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

  const DriveClubLeaderboardEntity({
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

  List<DriveClubEntryEntity> entriesFor(DriveClubCategory category) =>
      category == DriveClubCategory.mobil ? mobilEntries : motorEntries;

  DriveClubEntryEntity currentUserFor(DriveClubCategory category) =>
      category == DriveClubCategory.mobil ? currentUserMobil : currentUserMotor;

  @override
  List<Object?> get props => [
        seasonName,
        seasonEndsAt,
        topThreeReward,
        topThreeBonus,
        topTenReward,
        topTenBonus,
        mobilEntries,
        motorEntries,
        currentUserMobil,
        currentUserMotor,
      ];
}
