import 'package:equatable/equatable.dart';

enum SpkStatusFilter { all, pending, confirmed, completed }

abstract class SpkListEvent extends Equatable {
  const SpkListEvent();

  @override
  List<Object?> get props => [];
}

class LoadSpkListEvent extends SpkListEvent {
  const LoadSpkListEvent();
}

class SelectSpkFilterEvent extends SpkListEvent {
  final SpkStatusFilter filter;

  const SelectSpkFilterEvent(this.filter);

  @override
  List<Object?> get props => [filter];
}
