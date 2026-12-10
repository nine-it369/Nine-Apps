import 'package:equatable/equatable.dart';

abstract class GarageLandingEvent extends Equatable {
  const GarageLandingEvent();

  @override
  List<Object?> get props => [];
}

class LoadGarageLandingEvent extends GarageLandingEvent {
  const LoadGarageLandingEvent();
}

class SelectGarageCategoryEvent extends GarageLandingEvent {
  final String categoryKey;

  const SelectGarageCategoryEvent(this.categoryKey);

  @override
  List<Object?> get props => [categoryKey];
}
