import 'package:equatable/equatable.dart';
import '../../domain/entities/accessory_hub_entity.dart';

enum AccessoriesStatus { initial, loading, loaded, failure }

class AccessoriesState extends Equatable {
  final AccessoriesStatus status;
  final AccessoryCategory selectedCategory;
  final AccessoryHubSummaryEntity? summary;
  final String? errorMessage;

  const AccessoriesState({
    this.status = AccessoriesStatus.initial,
    this.selectedCategory = AccessoryCategory.all,
    this.summary,
    this.errorMessage,
  });

  AccessoriesState copyWith({
    AccessoriesStatus? status,
    AccessoryCategory? selectedCategory,
    AccessoryHubSummaryEntity? summary,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AccessoriesState(
      status: status ?? this.status,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      summary: summary ?? this.summary,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, selectedCategory, summary, errorMessage];
}
