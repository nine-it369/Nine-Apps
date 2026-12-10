import 'package:flutter_bloc/flutter_bloc.dart';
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
}
