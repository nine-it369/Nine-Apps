import 'package:equatable/equatable.dart';
import '../../domain/entities/global_search_entity.dart';

enum SearchLoadStatus { initial, loading, loaded, error, unavailable }

class GlobalSearchState extends Equatable {
  final SearchLoadStatus status;
  final String query;
  final SearchScope selectedScope;
  final List<String> popularQueries;
  final List<SearchResultItemEntity> allItems;
  final List<SearchResultItemEntity> filteredItems;
  final String? errorMessage;

  const GlobalSearchState({
    this.status = SearchLoadStatus.initial,
    this.query = '',
    this.selectedScope = SearchScope.all,
    this.popularQueries = const [],
    this.allItems = const [],
    this.filteredItems = const [],
    this.errorMessage,
  });

  bool get isDiscoveryMode => query.trim().isEmpty && selectedScope == SearchScope.all;

  GlobalSearchState copyWith({
    SearchLoadStatus? status,
    String? query,
    SearchScope? selectedScope,
    List<String>? popularQueries,
    List<SearchResultItemEntity>? allItems,
    List<SearchResultItemEntity>? filteredItems,
    String? errorMessage,
    bool clearError = false,
  }) {
    return GlobalSearchState(
      status: status ?? this.status,
      query: query ?? this.query,
      selectedScope: selectedScope ?? this.selectedScope,
      popularQueries: popularQueries ?? this.popularQueries,
      allItems: allItems ?? this.allItems,
      filteredItems: filteredItems ?? this.filteredItems,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        query,
        selectedScope,
        popularQueries,
        allItems,
        filteredItems,
        errorMessage,
      ];
}
