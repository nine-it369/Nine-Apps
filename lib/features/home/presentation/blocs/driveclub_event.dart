import 'package:equatable/equatable.dart';
import '../../domain/entities/driveclub_entity.dart';

abstract class DriveClubEvent extends Equatable {
  const DriveClubEvent();

  @override
  List<Object?> get props => [];
}

class LoadDriveClubEvent extends DriveClubEvent {
  const LoadDriveClubEvent();
}

class SelectDriveClubCategoryEvent extends DriveClubEvent {
  final DriveClubCategory category;

  const SelectDriveClubCategoryEvent(this.category);

  @override
  List<Object?> get props => [category];
}
