import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/gps_entities.dart';
import '../../domain/usecases/gps_usecases.dart';

enum GpsLoadStatus { initial, loading, loaded, error }

abstract class GpsEvent extends Equatable {
  const GpsEvent();

  @override
  List<Object?> get props => [];
}

class LoadGpsOverviewEvent extends GpsEvent {
  const LoadGpsOverviewEvent();
}

class RefreshGpsLocationEvent extends GpsEvent {
  const RefreshGpsLocationEvent();
}

class ToggleGpsSatelliteLayerEvent extends GpsEvent {
  const ToggleGpsSatelliteLayerEvent();
}

class ChangeGpsBatteryModeEvent extends GpsEvent {
  final GpsBatteryMode mode;

  const ChangeGpsBatteryModeEvent(this.mode);

  @override
  List<Object?> get props => [mode];
}

class SelectGeofenceCategoryEvent extends GpsEvent {
  final GeofenceCategory category;

  const SelectGeofenceCategoryEvent(this.category);

  @override
  List<Object?> get props => [category];
}

class ApplyGeofenceLandmarkEvent extends GpsEvent {
  final GeofenceLandmarkEntity landmark;

  const ApplyGeofenceLandmarkEvent(this.landmark);

  @override
  List<Object?> get props => [landmark];
}

class AddGeofencePointEvent extends GpsEvent {
  final GeofencePointEntity point;

  const AddGeofencePointEvent(this.point);

  @override
  List<Object?> get props => [point];
}

class UndoGeofencePointEvent extends GpsEvent {
  const UndoGeofencePointEvent();
}

class ClearGeofencePointsEvent extends GpsEvent {
  const ClearGeofencePointsEvent();
}

class ApplyGeofencePresetShapeEvent extends GpsEvent {
  final bool isLShape;

  const ApplyGeofencePresetShapeEvent({required this.isLShape});

  @override
  List<Object?> get props => [isLShape];
}

class SaveGeofenceAreaEvent extends GpsEvent {
  final String name;
  final bool notifyOnEnter;
  final bool notifyOnExit;

  const SaveGeofenceAreaEvent({
    required this.name,
    this.notifyOnEnter = true,
    this.notifyOnExit = true,
  });

  @override
  List<Object?> get props => [name, notifyOnEnter, notifyOnExit];
}

class ToggleGeofenceRuleEvent extends GpsEvent {
  final String zoneId;
  final bool? notifyOnEnter;
  final bool? notifyOnExit;

  const ToggleGeofenceRuleEvent({
    required this.zoneId,
    this.notifyOnEnter,
    this.notifyOnExit,
  });

  @override
  List<Object?> get props => [zoneId, notifyOnEnter, notifyOnExit];
}

class DeleteGeofenceZoneEvent extends GpsEvent {
  final String zoneId;

  const DeleteGeofenceZoneEvent(this.zoneId);

  @override
  List<Object?> get props => [zoneId];
}

class SelectPlaybackTripEvent extends GpsEvent {
  final int index;

  const SelectPlaybackTripEvent(this.index);

  @override
  List<Object?> get props => [index];
}

class ScrubPlaybackProgressEvent extends GpsEvent {
  final double progress;

  const ScrubPlaybackProgressEvent(this.progress);

  @override
  List<Object?> get props => [progress];
}

class TogglePlaybackPlayEvent extends GpsEvent {
  const TogglePlaybackPlayEvent();
}

class CyclePlaybackSpeedEvent extends GpsEvent {
  const CyclePlaybackSpeedEvent();
}

class ResetPlaybackEvent extends GpsEvent {
  const ResetPlaybackEvent();
}

class CreateShareLocationEvent extends GpsEvent {
  final GpsShareDuration duration;

  const CreateShareLocationEvent(this.duration);

  @override
  List<Object?> get props => [duration];
}

class RevokeShareLocationEvent extends GpsEvent {
  const RevokeShareLocationEvent();
}

class GpsState extends Equatable {
  final GpsLoadStatus status;
  final GpsTelemetryEntity? telemetry;
  final List<GeofenceZoneEntity> zones;
  final List<GeofenceLandmarkEntity> landmarks;
  final List<GpsTripHistoryEntity> trips;
  final bool isSatelliteLayer;
  final GeofenceCategory selectedCategory;
  final List<GeofencePointEntity> draftPolygon;
  final String draftZoneName;
  final int selectedTripIndex;
  final double playbackProgress;
  final bool isPlayingPlayback;
  final int playbackSpeed;
  final GpsShareLinkEntity? activeShareLink;
  final String? feedbackMessage;
  final String? errorMessage;

  const GpsState({
    this.status = GpsLoadStatus.initial,
    this.telemetry,
    this.zones = const [],
    this.landmarks = const [],
    this.trips = const [],
    this.isSatelliteLayer = false,
    this.selectedCategory = GeofenceCategory.all,
    this.draftPolygon = const [],
    this.draftZoneName = '',
    this.selectedTripIndex = 0,
    this.playbackProgress = 0,
    this.isPlayingPlayback = false,
    this.playbackSpeed = 1,
    this.activeShareLink,
    this.feedbackMessage,
    this.errorMessage,
  });

  List<GeofenceLandmarkEntity> get filteredLandmarks {
    if (selectedCategory == GeofenceCategory.all) return landmarks;
    return landmarks.where((l) => l.category == selectedCategory).toList();
  }

  GpsTripHistoryEntity? get activeTrip {
    if (trips.isEmpty) return null;
    final idx = selectedTripIndex.clamp(0, trips.length - 1);
    return trips[idx];
  }

  GpsTripWaypointEntity? get currentPlaybackWaypoint {
    final trip = activeTrip;
    if (trip == null || trip.waypoints.isEmpty) return null;
    final maxIdx = trip.waypoints.length - 1;
    final idx = (playbackProgress.clamp(0.0, 1.0) * maxIdx).round();
    return trip.waypoints[idx];
  }

  GpsState copyWith({
    GpsLoadStatus? status,
    GpsTelemetryEntity? telemetry,
    List<GeofenceZoneEntity>? zones,
    List<GeofenceLandmarkEntity>? landmarks,
    List<GpsTripHistoryEntity>? trips,
    bool? isSatelliteLayer,
    GeofenceCategory? selectedCategory,
    List<GeofencePointEntity>? draftPolygon,
    String? draftZoneName,
    int? selectedTripIndex,
    double? playbackProgress,
    bool? isPlayingPlayback,
    int? playbackSpeed,
    GpsShareLinkEntity? activeShareLink,
    bool clearShareLink = false,
    String? feedbackMessage,
    String? errorMessage,
  }) {
    return GpsState(
      status: status ?? this.status,
      telemetry: telemetry ?? this.telemetry,
      zones: zones ?? this.zones,
      landmarks: landmarks ?? this.landmarks,
      trips: trips ?? this.trips,
      isSatelliteLayer: isSatelliteLayer ?? this.isSatelliteLayer,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      draftPolygon: draftPolygon ?? this.draftPolygon,
      draftZoneName: draftZoneName ?? this.draftZoneName,
      selectedTripIndex: selectedTripIndex ?? this.selectedTripIndex,
      playbackProgress: playbackProgress ?? this.playbackProgress,
      isPlayingPlayback: isPlayingPlayback ?? this.isPlayingPlayback,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      activeShareLink:
          clearShareLink ? null : (activeShareLink ?? this.activeShareLink),
      feedbackMessage: feedbackMessage,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        telemetry,
        zones,
        landmarks,
        trips,
        isSatelliteLayer,
        selectedCategory,
        draftPolygon,
        draftZoneName,
        selectedTripIndex,
        playbackProgress,
        isPlayingPlayback,
        playbackSpeed,
        activeShareLink,
        feedbackMessage,
        errorMessage,
      ];
}

class GpsBloc extends Bloc<GpsEvent, GpsState> {
  final GetGpsOverviewUseCase getOverviewUseCase;
  final RefreshGpsTelemetryUseCase refreshTelemetryUseCase;
  final SaveGeofenceZoneUseCase saveGeofenceZoneUseCase;
  final CreateGpsShareLinkUseCase createShareLinkUseCase;
  final RevokeGpsShareLinkUseCase revokeShareLinkUseCase;

  GpsBloc({
    required this.getOverviewUseCase,
    required this.refreshTelemetryUseCase,
    required this.saveGeofenceZoneUseCase,
    required this.createShareLinkUseCase,
    required this.revokeShareLinkUseCase,
  }) : super(const GpsState()) {
    on<LoadGpsOverviewEvent>(_onLoadOverview);
    on<RefreshGpsLocationEvent>(_onRefreshLocation);
    on<ToggleGpsSatelliteLayerEvent>(_onToggleLayer);
    on<ChangeGpsBatteryModeEvent>(_onChangeBatteryMode);
    on<SelectGeofenceCategoryEvent>(_onSelectCategory);
    on<ApplyGeofenceLandmarkEvent>(_onApplyLandmark);
    on<AddGeofencePointEvent>(_onAddPoint);
    on<UndoGeofencePointEvent>(_onUndoPoint);
    on<ClearGeofencePointsEvent>(_onClearPoints);
    on<ApplyGeofencePresetShapeEvent>(_onApplyPreset);
    on<SaveGeofenceAreaEvent>(_onSaveZone);
    on<ToggleGeofenceRuleEvent>(_onToggleRule);
    on<DeleteGeofenceZoneEvent>(_onDeleteZone);
    on<SelectPlaybackTripEvent>(_onSelectTrip);
    on<ScrubPlaybackProgressEvent>(_onScrubProgress);
    on<TogglePlaybackPlayEvent>(_onTogglePlayback);
    on<CyclePlaybackSpeedEvent>(_onCycleSpeed);
    on<ResetPlaybackEvent>(_onResetPlayback);
    on<CreateShareLocationEvent>(_onCreateShareLink);
    on<RevokeShareLocationEvent>(_onRevokeShareLink);
  }

  Future<void> _onLoadOverview(
    LoadGpsOverviewEvent event,
    Emitter<GpsState> emit,
  ) async {
    emit(state.copyWith(status: GpsLoadStatus.loading));
    final result = await getOverviewUseCase(const NoParams());
    result.fold(
      (failure) => emit(state.copyWith(
        status: GpsLoadStatus.error,
        errorMessage: failure.message,
      )),
      (overview) {
        final firstPoly = overview.zones.isNotEmpty
            ? overview.zones.first.points
            : const <GeofencePointEntity>[];
        emit(state.copyWith(
          status: GpsLoadStatus.loaded,
          telemetry: overview.telemetry,
          zones: overview.zones,
          landmarks: overview.landmarks,
          trips: overview.trips,
          draftPolygon: firstPoly,
          draftZoneName: overview.zones.isNotEmpty
              ? overview.zones.first.name
              : state.draftZoneName,
        ));
      },
    );
  }

  Future<void> _onRefreshLocation(
    RefreshGpsLocationEvent event,
    Emitter<GpsState> emit,
  ) async {
    final result = await refreshTelemetryUseCase(const NoParams());
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (telemetry) => emit(state.copyWith(
        telemetry: telemetry,
        feedbackMessage: 'Posisi GPS diperbarui.',
      )),
    );
  }

  void _onToggleLayer(
    ToggleGpsSatelliteLayerEvent event,
    Emitter<GpsState> emit,
  ) {
    emit(state.copyWith(isSatelliteLayer: !state.isSatelliteLayer));
  }

  void _onChangeBatteryMode(
    ChangeGpsBatteryModeEvent event,
    Emitter<GpsState> emit,
  ) {
    final current = state.telemetry;
    if (current == null) return;
    emit(state.copyWith(
      telemetry: current.copyWith(batteryMode: event.mode),
      feedbackMessage: 'Mode daya GPS diperbarui.',
    ));
  }

  void _onSelectCategory(
    SelectGeofenceCategoryEvent event,
    Emitter<GpsState> emit,
  ) {
    emit(state.copyWith(selectedCategory: event.category));
  }

  void _onApplyLandmark(
    ApplyGeofenceLandmarkEvent event,
    Emitter<GpsState> emit,
  ) {
    emit(state.copyWith(
      draftPolygon: event.landmark.defaultPolygon,
      draftZoneName: event.landmark.name,
      feedbackMessage: 'Template area ${event.landmark.name} diterapkan.',
    ));
  }

  void _onAddPoint(AddGeofencePointEvent event, Emitter<GpsState> emit) {
    final updated = List<GeofencePointEntity>.from(state.draftPolygon)
      ..add(event.point);
    emit(state.copyWith(draftPolygon: updated));
  }

  void _onUndoPoint(UndoGeofencePointEvent event, Emitter<GpsState> emit) {
    if (state.draftPolygon.isEmpty) return;
    final updated = List<GeofencePointEntity>.from(state.draftPolygon)
      ..removeLast();
    emit(state.copyWith(draftPolygon: updated));
  }

  void _onClearPoints(ClearGeofencePointsEvent event, Emitter<GpsState> emit) {
    emit(state.copyWith(draftPolygon: const []));
  }

  void _onApplyPreset(
    ApplyGeofencePresetShapeEvent event,
    Emitter<GpsState> emit,
  ) {
    final preset = event.isLShape
        ? const [
            GeofencePointEntity(x: 0.22, y: 0.24),
            GeofencePointEntity(x: 0.56, y: 0.24),
            GeofencePointEntity(x: 0.56, y: 0.50),
            GeofencePointEntity(x: 0.78, y: 0.50),
            GeofencePointEntity(x: 0.78, y: 0.72),
            GeofencePointEntity(x: 0.22, y: 0.72),
          ]
        : const [
            GeofencePointEntity(x: 0.24, y: 0.26),
            GeofencePointEntity(x: 0.74, y: 0.26),
            GeofencePointEntity(x: 0.74, y: 0.68),
            GeofencePointEntity(x: 0.24, y: 0.68),
          ];
    emit(state.copyWith(draftPolygon: preset));
  }

  Future<void> _onSaveZone(
    SaveGeofenceAreaEvent event,
    Emitter<GpsState> emit,
  ) async {
    final trimmedName = event.name.trim();
    if (trimmedName.isEmpty || state.draftPolygon.length < 3) {
      emit(state.copyWith(
        errorMessage: 'Isi nama area dan tandai minimal 3 titik geofence.',
      ));
      return;
    }

    final zone = GeofenceZoneEntity(
      id: 'geo-${DateTime.now().millisecondsSinceEpoch}',
      name: trimmedName,
      category: state.selectedCategory == GeofenceCategory.all
          ? GeofenceCategory.building
          : state.selectedCategory,
      points: state.draftPolygon,
      notifyOnEnter: event.notifyOnEnter,
      notifyOnExit: event.notifyOnExit,
    );

    final result = await saveGeofenceZoneUseCase(zone);
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (saved) {
        final updated = List<GeofenceZoneEntity>.from(state.zones)..add(saved);
        emit(state.copyWith(
          zones: updated,
          telemetry: state.telemetry?.copyWith(activeZoneName: saved.name),
          feedbackMessage: 'Area geofence "${saved.name}" tersimpan.',
        ));
      },
    );
  }

  void _onToggleRule(
    ToggleGeofenceRuleEvent event,
    Emitter<GpsState> emit,
  ) {
    final updated = state.zones.map((zone) {
      if (zone.id != event.zoneId) return zone;
      return zone.copyWith(
        notifyOnEnter: event.notifyOnEnter,
        notifyOnExit: event.notifyOnExit,
      );
    }).toList();
    emit(state.copyWith(zones: updated));
  }

  void _onDeleteZone(DeleteGeofenceZoneEvent event, Emitter<GpsState> emit) {
    final updated = state.zones.where((z) => z.id != event.zoneId).toList();
    emit(state.copyWith(
      zones: updated,
      feedbackMessage: 'Area geofence dihapus.',
    ));
  }

  void _onSelectTrip(SelectPlaybackTripEvent event, Emitter<GpsState> emit) {
    emit(state.copyWith(
      selectedTripIndex: event.index,
      playbackProgress: 0,
      isPlayingPlayback: false,
    ));
  }

  void _onScrubProgress(
    ScrubPlaybackProgressEvent event,
    Emitter<GpsState> emit,
  ) {
    emit(state.copyWith(playbackProgress: event.progress.clamp(0.0, 1.0)));
  }

  void _onTogglePlayback(
    TogglePlaybackPlayEvent event,
    Emitter<GpsState> emit,
  ) {
    emit(state.copyWith(isPlayingPlayback: !state.isPlayingPlayback));
  }

  void _onCycleSpeed(CyclePlaybackSpeedEvent event, Emitter<GpsState> emit) {
    final next = switch (state.playbackSpeed) {
      1 => 2,
      2 => 4,
      _ => 1,
    };
    emit(state.copyWith(playbackSpeed: next));
  }

  void _onResetPlayback(ResetPlaybackEvent event, Emitter<GpsState> emit) {
    emit(state.copyWith(playbackProgress: 0, isPlayingPlayback: false));
  }

  Future<void> _onCreateShareLink(
    CreateShareLocationEvent event,
    Emitter<GpsState> emit,
  ) async {
    final result = await createShareLinkUseCase(event.duration);
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (link) => emit(state.copyWith(
        activeShareLink: link,
        feedbackMessage: 'Tautan lokasi aktif selama ${event.duration.label}.',
      )),
    );
  }

  Future<void> _onRevokeShareLink(
    RevokeShareLocationEvent event,
    Emitter<GpsState> emit,
  ) async {
    final active = state.activeShareLink;
    if (active == null) return;
    final result = await revokeShareLinkUseCase(active.token);
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (_) => emit(state.copyWith(
        clearShareLink: true,
        feedbackMessage: 'Akses berbagi lokasi telah dicabut.',
      )),
    );
  }
}
