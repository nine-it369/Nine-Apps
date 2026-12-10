import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/global_search_entity.dart';
import '../../domain/usecases/home_usecases.dart';
import 'global_search_event.dart';
import 'global_search_state.dart';

class GlobalSearchBloc extends Bloc<GlobalSearchEvent, GlobalSearchState> {
  final GetGlobalSearchCatalogUseCase getSearchCatalogUseCase;

  GlobalSearchBloc({required this.getSearchCatalogUseCase})
      : super(const GlobalSearchState()) {
    on<LoadGlobalSearchEvent>(_onLoad);
    on<UpdateSearchQueryEvent>(_onUpdateQuery);
    on<SelectSearchScopeEvent>(_onSelectScope);
    on<ClearSearchQueryEvent>(_onClearQuery);
  }

  Future<void> _onLoad(
    LoadGlobalSearchEvent event,
    Emitter<GlobalSearchState> emit,
  ) async {
    emit(state.copyWith(status: SearchLoadStatus.loading, clearError: true));
    final result = await getSearchCatalogUseCase(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: failure is FeatureUnavailableFailure
              ? SearchLoadStatus.unavailable
              : SearchLoadStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (catalog) => emit(
        state.copyWith(
          status: SearchLoadStatus.loaded,
          popularQueries: catalog.popularQueries,
          allItems: catalog.items,
          filteredItems: _filter(catalog.items, state.query, state.selectedScope),
          clearError: true,
        ),
      ),
    );
  }

  void _onUpdateQuery(
    UpdateSearchQueryEvent event,
    Emitter<GlobalSearchState> emit,
  ) {
    emit(
      state.copyWith(
        query: event.query,
        filteredItems: _filter(state.allItems, event.query, state.selectedScope),
      ),
    );
  }

  void _onSelectScope(
    SelectSearchScopeEvent event,
    Emitter<GlobalSearchState> emit,
  ) {
    emit(
      state.copyWith(
        selectedScope: event.scope,
        filteredItems: _filter(state.allItems, state.query, event.scope),
      ),
    );
  }

  void _onClearQuery(
    ClearSearchQueryEvent event,
    Emitter<GlobalSearchState> emit,
  ) {
    emit(
      state.copyWith(
        query: '',
        filteredItems: _filter(state.allItems, '', state.selectedScope),
      ),
    );
  }

  /// Single-pass O(n) filter (Agents.md §3.10).
  List<SearchResultItemEntity> _filter(
    List<SearchResultItemEntity> source,
    String rawQuery,
    SearchScope scope,
  ) {
    final normalized = rawQuery.trim().toLowerCase();
    final results = <SearchResultItemEntity>[];
    for (final item in source) {
      if (scope != SearchScope.all && item.scope != scope) continue;
      if (normalized.isEmpty ||
          item.title.toLowerCase().contains(normalized) ||
          item.subtitle.toLowerCase().contains(normalized) ||
          item.badgeLabel.toLowerCase().contains(normalized)) {
        results.add(item);
      }
    }
    return results;
  }
}
