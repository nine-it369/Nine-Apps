import 'package:equatable/equatable.dart';
import '../../domain/entities/accessory_hub_entity.dart';

abstract class AccessoriesEvent extends Equatable {
  const AccessoriesEvent();

  @override
  List<Object?> get props => [];
}

class LoadAccessoriesHubEvent extends AccessoriesEvent {
  final String? vehicleId;

  const LoadAccessoriesHubEvent({this.vehicleId});

  @override
  List<Object?> get props => [vehicleId];
}

class SelectAccessoryCategoryEvent extends AccessoriesEvent {
  final AccessoryCategory category;

  const SelectAccessoryCategoryEvent(this.category);

  @override
  List<Object?> get props => [category];
}

/// Adds a wear part to the ones tracked by GPS distance.
class AddMaintenancePartEvent extends AccessoriesEvent {
  final MaintenancePartEntity part;

  const AddMaintenancePartEvent(this.part);

  @override
  List<Object?> get props => [part];
}

class RegisterPairedAccessoryEvent extends AccessoriesEvent {
  final PairedAccessoryItemEntity device;

  const RegisterPairedAccessoryEvent(this.device);

  @override
  List<Object?> get props => [device];
}
