import 'package:equatable/equatable.dart';

abstract class GarageLandingEvent extends Equatable {
  const GarageLandingEvent();

  @override
  List<Object?> get props => [];
}

class LoadGarageLandingEvent extends GarageLandingEvent {
  const LoadGarageLandingEvent();
}

/// `null` = all categories.
class SelectGarageCategoryEvent extends GarageLandingEvent {
  final int? categoryId;

  const SelectGarageCategoryEvent(this.categoryId);

  @override
  List<Object?> get props => [categoryId];
}
