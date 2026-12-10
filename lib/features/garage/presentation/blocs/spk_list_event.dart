import 'package:equatable/equatable.dart';

enum SpkStatusFilter { all, pending, confirmed, completed, cancelled }

abstract class SpkListEvent extends Equatable {
  const SpkListEvent();

  @override
  List<Object?> get props => [];
}

class LoadSpkListEvent extends SpkListEvent {
  const LoadSpkListEvent();
}

/// Loads the next backend page (fixed page size) when `SpkListState.hasMore`.
class LoadMoreSpkListEvent extends SpkListEvent {
  const LoadMoreSpkListEvent();
}

class SelectSpkFilterEvent extends SpkListEvent {
  final SpkStatusFilter filter;

  const SelectSpkFilterEvent(this.filter);

  @override
  List<Object?> get props => [filter];
}
