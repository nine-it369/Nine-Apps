import 'package:equatable/equatable.dart';
import '../../domain/entities/global_search_entity.dart';

abstract class GlobalSearchEvent extends Equatable {
  const GlobalSearchEvent();

  @override
  List<Object?> get props => [];
}

class LoadGlobalSearchEvent extends GlobalSearchEvent {
  const LoadGlobalSearchEvent();
}

class UpdateSearchQueryEvent extends GlobalSearchEvent {
  final String query;

  const UpdateSearchQueryEvent(this.query);

  @override
  List<Object?> get props => [query];
}

class SelectSearchScopeEvent extends GlobalSearchEvent {
  final SearchScope scope;

  const SelectSearchScopeEvent(this.scope);

  @override
  List<Object?> get props => [scope];
}

class ClearSearchQueryEvent extends GlobalSearchEvent {
  const ClearSearchQueryEvent();
}
