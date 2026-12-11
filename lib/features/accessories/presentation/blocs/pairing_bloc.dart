import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/accessory_hub_entity.dart';
import '../../domain/usecases/pairing_usecases.dart';

enum PairingLoadStatus { initial, loading, loaded, error }

abstract class PairingEvent extends Equatable {
  const PairingEvent();

  @override
  List<Object?> get props => [];
}

class LoadPairingOptionsEvent extends PairingEvent {
  const LoadPairingOptionsEvent();
}

class SelectPairingKindEvent extends PairingEvent {
  final PairingDeviceKind kind;

  const SelectPairingKindEvent(this.kind);

  @override
  List<Object?> get props => [kind];
}

class TogglePairingTorchEvent extends PairingEvent {
  const TogglePairingTorchEvent();
}

class SelectPairingVehicleEvent extends PairingEvent {
  final String vehicleName;

  const SelectPairingVehicleEvent(this.vehicleName);

  @override
  List<Object?> get props => [vehicleName];
}

class LookupPairingImeiEvent extends PairingEvent {
  final String imei;

  const LookupPairingImeiEvent(this.imei);

  @override
  List<Object?> get props => [imei];
}

class ResetDetectedDeviceEvent extends PairingEvent {
  const ResetDetectedDeviceEvent();
}

class PairingState extends Equatable {
  final PairingLoadStatus status;
  final List<String> availableVehicles;
  final PairingDeviceKind selectedKind;
  final bool isTorchOn;
  final String selectedVehicle;
  final bool isLookingUp;
  final PairedAccessoryItemEntity? detectedDevice;
  final String? errorMessage;

  const PairingState({
    this.status = PairingLoadStatus.initial,
    this.availableVehicles = const [],
    this.selectedKind = PairingDeviceKind.gps,
    this.isTorchOn = false,
    this.selectedVehicle = '',
    this.isLookingUp = false,
    this.detectedDevice,
    this.errorMessage,
  });

  PairingState copyWith({
    PairingLoadStatus? status,
    List<String>? availableVehicles,
    PairingDeviceKind? selectedKind,
    bool? isTorchOn,
    String? selectedVehicle,
    bool? isLookingUp,
    PairedAccessoryItemEntity? detectedDevice,
    bool clearDetected = false,
    String? errorMessage,
  }) {
    return PairingState(
      status: status ?? this.status,
      availableVehicles: availableVehicles ?? this.availableVehicles,
      selectedKind: selectedKind ?? this.selectedKind,
      isTorchOn: isTorchOn ?? this.isTorchOn,
      selectedVehicle: selectedVehicle ?? this.selectedVehicle,
      isLookingUp: isLookingUp ?? this.isLookingUp,
      detectedDevice:
          clearDetected ? null : (detectedDevice ?? this.detectedDevice),
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        availableVehicles,
        selectedKind,
        isTorchOn,
        selectedVehicle,
        isLookingUp,
        detectedDevice,
        errorMessage,
      ];
}

class PairingBloc extends Bloc<PairingEvent, PairingState> {
  final GetPairingVehiclesUseCase getPairingVehiclesUseCase;
  final LookupPairingDeviceUseCase lookupPairingDeviceUseCase;

  PairingBloc({
    required this.getPairingVehiclesUseCase,
    required this.lookupPairingDeviceUseCase,
  }) : super(const PairingState()) {
    on<LoadPairingOptionsEvent>(_onLoadOptions);
    on<SelectPairingKindEvent>(_onSelectKind);
    on<TogglePairingTorchEvent>(_onToggleTorch);
    on<SelectPairingVehicleEvent>(_onSelectVehicle);
    on<LookupPairingImeiEvent>(_onLookupImei);
    on<ResetDetectedDeviceEvent>(_onResetDetected);
  }

  Future<void> _onLoadOptions(
    LoadPairingOptionsEvent event,
    Emitter<PairingState> emit,
  ) async {
    emit(state.copyWith(status: PairingLoadStatus.loading));
    final result = await getPairingVehiclesUseCase(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: PairingLoadStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (vehicles) => emit(
        state.copyWith(
          status: PairingLoadStatus.loaded,
          availableVehicles: vehicles,
          selectedVehicle: vehicles.isNotEmpty ? vehicles.first : '',
        ),
      ),
    );
  }

  void _onSelectKind(
    SelectPairingKindEvent event,
    Emitter<PairingState> emit,
  ) {
    emit(state.copyWith(selectedKind: event.kind, clearDetected: true));
  }

  void _onToggleTorch(
    TogglePairingTorchEvent event,
    Emitter<PairingState> emit,
  ) {
    emit(state.copyWith(isTorchOn: !state.isTorchOn));
  }

  void _onSelectVehicle(
    SelectPairingVehicleEvent event,
    Emitter<PairingState> emit,
  ) {
    emit(state.copyWith(selectedVehicle: event.vehicleName));
  }

  Future<void> _onLookupImei(
    LookupPairingImeiEvent event,
    Emitter<PairingState> emit,
  ) async {
    final cleaned = event.imei.trim().toUpperCase();
    if (cleaned.length < 6) {
      emit(
        state.copyWith(
          errorMessage: 'Masukkan minimal 6 karakter IMEI / Nomor Seri perangkat.',
        ),
      );
      return;
    }

    if (state.selectedVehicle.isEmpty) {
      emit(
        state.copyWith(
          errorMessage: 'Pilih kendaraan target terlebih dahulu.',
        ),
      );
      return;
    }

    emit(state.copyWith(isLookingUp: true));
    final result = await lookupPairingDeviceUseCase(
      LookupPairingDeviceParams(
        kind: state.selectedKind,
        imei: cleaned,
        vehicleName: state.selectedVehicle,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          isLookingUp: false,
          errorMessage: failure.message,
        ),
      ),
      (device) => emit(
        state.copyWith(
          isLookingUp: false,
          detectedDevice: device,
        ),
      ),
    );
  }

  void _onResetDetected(
    ResetDetectedDeviceEvent event,
    Emitter<PairingState> emit,
  ) {
    emit(state.copyWith(clearDetected: true));
  }
}
