import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/dashcam_entities.dart';
import '../../domain/usecases/dashcam_usecases.dart';

enum DashcamLoadStatus { initial, loading, loaded, error }

abstract class DashcamEvent extends Equatable {
  const DashcamEvent();

  @override
  List<Object?> get props => [];
}

class LoadDashcamEvent extends DashcamEvent {
  const LoadDashcamEvent();
}

class ToggleDashcamLiveStreamEvent extends DashcamEvent {
  const ToggleDashcamLiveStreamEvent();
}

class SwitchDashcamCameraAngleEvent extends DashcamEvent {
  const SwitchDashcamCameraAngleEvent();
}

class CaptureDashcamSnapshotEvent extends DashcamEvent {
  const CaptureDashcamSnapshotEvent();
}

class FilterDashcamClipsEvent extends DashcamEvent {
  final DashcamClipCategory category;

  const FilterDashcamClipsEvent(this.category);

  @override
  List<Object?> get props => [category];
}

class UpdateDashcamPrivacyEvent extends DashcamEvent {
  final bool? audioMuted;
  final bool? gpsStampHidden;
  final bool? parkingGuardEnabled;

  const UpdateDashcamPrivacyEvent({
    this.audioMuted,
    this.gpsStampHidden,
    this.parkingGuardEnabled,
  });

  @override
  List<Object?> get props => [audioMuted, gpsStampHidden, parkingGuardEnabled];
}

class DashcamState extends Equatable {
  final DashcamLoadStatus status;
  final DashcamStatusEntity? device;
  final bool isStreaming;
  final DashcamCameraAngle activeAngle;
  final DashcamClipCategory selectedFilter;
  final String? feedbackMessage;
  final String? errorMessage;

  const DashcamState({
    this.status = DashcamLoadStatus.initial,
    this.device,
    this.isStreaming = true,
    this.activeAngle = DashcamCameraAngle.front,
    this.selectedFilter = DashcamClipCategory.all,
    this.feedbackMessage,
    this.errorMessage,
  });

  List<DashcamClipEntity> get filteredClips {
    final all = device?.clips ?? const <DashcamClipEntity>[];
    if (selectedFilter == DashcamClipCategory.all) return all;
    return all.where((c) => c.category == selectedFilter).toList();
  }

  DashcamState copyWith({
    DashcamLoadStatus? status,
    DashcamStatusEntity? device,
    bool? isStreaming,
    DashcamCameraAngle? activeAngle,
    DashcamClipCategory? selectedFilter,
    String? feedbackMessage,
    String? errorMessage,
  }) {
    return DashcamState(
      status: status ?? this.status,
      device: device ?? this.device,
      isStreaming: isStreaming ?? this.isStreaming,
      activeAngle: activeAngle ?? this.activeAngle,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      feedbackMessage: feedbackMessage,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        device,
        isStreaming,
        activeAngle,
        selectedFilter,
        feedbackMessage,
        errorMessage,
      ];
}

class DashcamBloc extends Bloc<DashcamEvent, DashcamState> {
  final GetDashcamStatusUseCase getStatusUseCase;
  final CaptureDashcamSnapshotUseCase captureSnapshotUseCase;

  DashcamBloc({
    required this.getStatusUseCase,
    required this.captureSnapshotUseCase,
  }) : super(const DashcamState()) {
    on<LoadDashcamEvent>(_onLoad);
    on<ToggleDashcamLiveStreamEvent>(_onToggleStream);
    on<SwitchDashcamCameraAngleEvent>(_onSwitchAngle);
    on<CaptureDashcamSnapshotEvent>(_onCaptureSnapshot);
    on<FilterDashcamClipsEvent>(_onFilterClips);
    on<UpdateDashcamPrivacyEvent>(_onUpdatePrivacy);
  }

  Future<void> _onLoad(
    LoadDashcamEvent event,
    Emitter<DashcamState> emit,
  ) async {
    emit(state.copyWith(status: DashcamLoadStatus.loading));
    final result = await getStatusUseCase(const NoParams());
    result.fold(
      (failure) => emit(state.copyWith(
        status: DashcamLoadStatus.error,
        errorMessage: failure.message,
      )),
      (device) => emit(state.copyWith(
        status: DashcamLoadStatus.loaded,
        device: device,
      )),
    );
  }

  void _onToggleStream(
    ToggleDashcamLiveStreamEvent event,
    Emitter<DashcamState> emit,
  ) {
    emit(state.copyWith(isStreaming: !state.isStreaming));
  }

  void _onSwitchAngle(
    SwitchDashcamCameraAngleEvent event,
    Emitter<DashcamState> emit,
  ) {
    final next = state.activeAngle == DashcamCameraAngle.front
        ? DashcamCameraAngle.rear
        : DashcamCameraAngle.front;
    emit(state.copyWith(
      activeAngle: next,
      feedbackMessage: next == DashcamCameraAngle.front
          ? 'Kamera beralih ke Depan (4K).'
          : 'Kamera beralih ke Belakang (1080p).',
    ));
  }

  Future<void> _onCaptureSnapshot(
    CaptureDashcamSnapshotEvent event,
    Emitter<DashcamState> emit,
  ) async {
    final current = state.device;
    if (current == null) return;
    final result = await captureSnapshotUseCase(state.activeAngle);
    result.fold(
      (failure) => emit(state.copyWith(errorMessage: failure.message)),
      (clip) {
        final updated = [clip, ...current.clips];
        emit(state.copyWith(
          device: current.copyWith(clips: updated),
          feedbackMessage: 'Snapshot disimpan ke Galeri Rekaman.',
        ));
      },
    );
  }

  void _onFilterClips(
    FilterDashcamClipsEvent event,
    Emitter<DashcamState> emit,
  ) {
    emit(state.copyWith(selectedFilter: event.category));
  }

  void _onUpdatePrivacy(
    UpdateDashcamPrivacyEvent event,
    Emitter<DashcamState> emit,
  ) {
    final current = state.device;
    if (current == null) return;
    emit(state.copyWith(
      device: current.copyWith(
        privacyAudioMuted: event.audioMuted,
        privacyGpsStampHidden: event.gpsStampHidden,
        parkingGuardEnabled: event.parkingGuardEnabled,
      ),
      feedbackMessage: 'Pengaturan privasi Dashcam diperbarui.',
    ));
  }
}
