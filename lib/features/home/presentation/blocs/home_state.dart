import 'package:equatable/equatable.dart';
import '../../domain/entities/home_cockpit_entity.dart';

enum HomeLoadStatus { initial, loading, loaded, error, unavailable }

class HomeState extends Equatable {
  final HomeLoadStatus status;
  final HomeCockpitSummaryEntity? summary;
  final HomeHeroDevice selectedHeroDevice;
  final bool isRefreshingGps;
  final String? errorMessage;

  const HomeState({
    this.status = HomeLoadStatus.initial,
    this.summary,
    this.selectedHeroDevice = HomeHeroDevice.gps,
    this.isRefreshingGps = false,
    this.errorMessage,
  });

  HomeVehicleEntity? get activeVehicle => summary?.activeVehicle;

  HomeState copyWith({
    HomeLoadStatus? status,
    HomeCockpitSummaryEntity? summary,
    HomeHeroDevice? selectedHeroDevice,
    bool? isRefreshingGps,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HomeState(
      status: status ?? this.status,
      summary: summary ?? this.summary,
      selectedHeroDevice: selectedHeroDevice ?? this.selectedHeroDevice,
      isRefreshingGps: isRefreshingGps ?? this.isRefreshingGps,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        summary,
        selectedHeroDevice,
        isRefreshingGps,
        errorMessage,
      ];
}
