import 'package:equatable/equatable.dart';
import '../../domain/entities/driveclub_entity.dart';

enum DriveClubLoadStatus { initial, loading, loaded, error, unavailable }

class DriveClubState extends Equatable {
  final DriveClubLoadStatus status;
  final DriveClubLeaderboardEntity? leaderboard;
  final DriveClubCategory selectedCategory;
  final String? errorMessage;

  const DriveClubState({
    this.status = DriveClubLoadStatus.initial,
    this.leaderboard,
    this.selectedCategory = DriveClubCategory.mobil,
    this.errorMessage,
  });

  List<DriveClubEntryEntity> get activeEntries =>
      leaderboard?.entriesFor(selectedCategory) ?? const [];

  DriveClubEntryEntity? get currentUserEntry =>
      leaderboard?.currentUserFor(selectedCategory);

  DriveClubState copyWith({
    DriveClubLoadStatus? status,
    DriveClubLeaderboardEntity? leaderboard,
    DriveClubCategory? selectedCategory,
    String? errorMessage,
    bool clearError = false,
  }) {
    return DriveClubState(
      status: status ?? this.status,
      leaderboard: leaderboard ?? this.leaderboard,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, leaderboard, selectedCategory, errorMessage];
}
