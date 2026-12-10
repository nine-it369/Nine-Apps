import 'package:equatable/equatable.dart';
import '../../domain/entities/home_cockpit_entity.dart';

abstract class HomeEvent extends Equatable {
  const HomeEvent();

  @override
  List<Object?> get props => [];
}

class LoadHomeCockpitEvent extends HomeEvent {
  final String? vehicleId;

  const LoadHomeCockpitEvent({this.vehicleId});

  @override
  List<Object?> get props => [vehicleId];
}

class SelectHomeVehicleEvent extends HomeEvent {
  final String vehicleId;

  const SelectHomeVehicleEvent(this.vehicleId);

  @override
  List<Object?> get props => [vehicleId];
}

class SelectHomeHeroDeviceEvent extends HomeEvent {
  final HomeHeroDevice device;

  const SelectHomeHeroDeviceEvent(this.device);

  @override
  List<Object?> get props => [device];
}

class RefreshHomeGpsEvent extends HomeEvent {
  const RefreshHomeGpsEvent();
}

class ToggleDashcamCameraEvent extends HomeEvent {
  const ToggleDashcamCameraEvent();
}

class ToggleDashcamStreamEvent extends HomeEvent {
  const ToggleDashcamStreamEvent();
}
