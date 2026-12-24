import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/accessory_hub_entity.dart';
import '../../domain/usecases/get_accessory_hub_summary_usecase.dart';
import 'accessories_event.dart';
import 'accessories_state.dart';

class AccessoriesBloc extends Bloc<AccessoriesEvent, AccessoriesState> {
  final GetAccessoryHubSummaryUseCase getAccessoryHubSummaryUseCase;

  AccessoriesBloc({
    required this.getAccessoryHubSummaryUseCase,
  }) : super(const AccessoriesState()) {
    on<LoadAccessoriesHubEvent>(_onLoadHub);
    on<SelectAccessoryCategoryEvent>(_onSelectCategory);
    on<RegisterPairedAccessoryEvent>(_onRegisterPairedAccessory);
    on<AddMaintenancePartEvent>(_onAddMaintenancePart);
  }

  Future<void> _onLoadHub(
    LoadAccessoriesHubEvent event,
    Emitter<AccessoriesState> emit,
  ) async {
    emit(state.copyWith(status: AccessoriesStatus.loading, clearError: true));

    final result = await getAccessoryHubSummaryUseCase(event.vehicleId);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AccessoriesStatus.failure,
          errorMessage: failure.message,
        ),
      ),
      (summary) => emit(
        state.copyWith(
          status: AccessoriesStatus.loaded,
          summary: summary,
          clearError: true,
        ),
      ),
    );
  }

  void _onSelectCategory(
    SelectAccessoryCategoryEvent event,
    Emitter<AccessoriesState> emit,
  ) {
    emit(state.copyWith(selectedCategory: event.category));
  }

  void _onAddMaintenancePart(
    AddMaintenancePartEvent event,
    Emitter<AccessoriesState> emit,
  ) {
    final current = state.summary;
    if (current == null) return;
    emit(
      state.copyWith(
        summary: current.copyWith(
          maintenanceParts: [...current.maintenanceParts, event.part],
        ),
      ),
    );
  }

  void _onRegisterPairedAccessory(
    RegisterPairedAccessoryEvent event,
    Emitter<AccessoriesState> emit,
  ) {
    final current = state.summary;
    if (current == null) return;
    final updated = List<PairedAccessoryItemEntity>.from(
      current.extraPairedDevices,
    )..add(event.device);
    emit(
      state.copyWith(
        summary: current.copyWith(extraPairedDevices: updated),
      ),
    );
  }
}
