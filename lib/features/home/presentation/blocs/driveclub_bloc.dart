import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/home_usecases.dart';
import 'driveclub_event.dart';
import 'driveclub_state.dart';

class DriveClubBloc extends Bloc<DriveClubEvent, DriveClubState> {
  final GetDriveClubLeaderboardUseCase getDriveClubLeaderboardUseCase;

  DriveClubBloc({required this.getDriveClubLeaderboardUseCase})
      : super(const DriveClubState()) {
    on<LoadDriveClubEvent>(_onLoad);
    on<SelectDriveClubCategoryEvent>(_onSelectCategory);
  }

  Future<void> _onLoad(
    LoadDriveClubEvent event,
    Emitter<DriveClubState> emit,
  ) async {
    emit(state.copyWith(status: DriveClubLoadStatus.loading, clearError: true));
    final result = await getDriveClubLeaderboardUseCase(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: failure is FeatureUnavailableFailure
              ? DriveClubLoadStatus.unavailable
              : DriveClubLoadStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (leaderboard) => emit(
        state.copyWith(
          status: DriveClubLoadStatus.loaded,
          leaderboard: leaderboard,
          clearError: true,
        ),
      ),
    );
  }

  void _onSelectCategory(
    SelectDriveClubCategoryEvent event,
    Emitter<DriveClubState> emit,
  ) {
    emit(state.copyWith(selectedCategory: event.category));
  }
}
