import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/home_cockpit_entity.dart';
import '../../domain/usecases/home_usecases.dart';
import 'home_event.dart';
import 'home_state.dart';

class HomeBloc extends Bloc<HomeEvent, HomeState> {
  final GetHomeCockpitUseCase getHomeCockpitUseCase;
  final RefreshHomeGpsUseCase refreshHomeGpsUseCase;

  HomeBloc({
    required this.getHomeCockpitUseCase,
    required this.refreshHomeGpsUseCase,
  }) : super(const HomeState()) {
    on<LoadHomeCockpitEvent>(_onLoad);
    on<SelectHomeVehicleEvent>(_onSelectVehicle);
    on<SelectHomeHeroDeviceEvent>(_onSelectHeroDevice);
    on<RefreshHomeGpsEvent>(_onRefreshGps);
    on<ToggleDashcamCameraEvent>(_onToggleDashcamCamera);
    on<ToggleDashcamStreamEvent>(_onToggleDashcamStream);
  }

  Future<void> _onLoad(LoadHomeCockpitEvent event, Emitter<HomeState> emit) async {
    emit(state.copyWith(status: HomeLoadStatus.loading, clearError: true));
    final result = await getHomeCockpitUseCase(event.vehicleId);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: failure is FeatureUnavailableFailure
              ? HomeLoadStatus.unavailable
              : HomeLoadStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (summary) => _emitLoaded(summary, emit),
    );
  }

  /// Keeps the current cockpit visible on failure; the screen surfaces
  /// [HomeState.errorMessage] as a one-shot SnackBar.
  Future<void> _onSelectVehicle(
    SelectHomeVehicleEvent event,
    Emitter<HomeState> emit,
  ) async {
    final result = await getHomeCockpitUseCase(event.vehicleId);
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (summary) => _emitLoaded(summary, emit),
    );
  }

  void _emitLoaded(HomeCockpitSummaryEntity summary, Emitter<HomeState> emit) {
    emit(
      state.copyWith(
        status: HomeLoadStatus.loaded,
        summary: summary,
        selectedHeroDevice: summary.activeVehicle?.defaultHeroDevice ?? HomeHeroDevice.empty,
        clearError: true,
      ),
    );
  }

  void _onSelectHeroDevice(SelectHomeHeroDeviceEvent event, Emitter<HomeState> emit) {
    emit(state.copyWith(selectedHeroDevice: event.device, clearError: true));
  }

  Future<void> _onRefreshGps(RefreshHomeGpsEvent event, Emitter<HomeState> emit) async {
    final current = state.summary;
    if (current == null || state.isRefreshingGps) return;

    emit(state.copyWith(isRefreshingGps: true, clearError: true));
    final result = await refreshHomeGpsUseCase(current.activeVehicleId);
    result.fold(
      (failure) => emit(
        state.copyWith(isRefreshingGps: false, errorMessage: failure.message),
      ),
      (gps) => emit(
        state.copyWith(
          isRefreshingGps: false,
          summary: current.copyWith(gpsSnapshot: gps),
          clearError: true,
        ),
      ),
    );
  }

  void _onToggleDashcamCamera(ToggleDashcamCameraEvent event, Emitter<HomeState> emit) {
    _updateDashcam(emit, (d) => d.copyWith(isRearCamera: !d.isRearCamera));
  }

  void _onToggleDashcamStream(ToggleDashcamStreamEvent event, Emitter<HomeState> emit) {
    _updateDashcam(emit, (d) => d.copyWith(isStreaming: !d.isStreaming));
  }

  void _updateDashcam(
    Emitter<HomeState> emit,
    HomeDashcamSnapshotEntity Function(HomeDashcamSnapshotEntity) update,
  ) {
    final current = state.summary;
    if (current == null) return;
    emit(
      state.copyWith(
        summary: current.copyWith(dashcamSnapshot: update(current.dashcamSnapshot)),
      ),
    );
  }
}
