import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/customer_account_entities.dart';
import '../../domain/repositories/i_customer_account_repository.dart';

class AddressFormState extends Equatable {
  final Map<RegionLevel, List<RegionEntity>> options;
  final Map<RegionLevel, RegionEntity> selected;

  /// Level whose options are being loaded.
  final RegionLevel? loading;

  /// Level whose options could not be loaded, and can be retried.
  final RegionLevel? failed;
  final bool isSaving;
  final bool isSaved;
  final String? errorMessage;

  const AddressFormState({
    this.options = const {},
    this.selected = const {},
    this.loading,
    this.failed,
    this.isSaving = false,
    this.isSaved = false,
    this.errorMessage,
  });

  bool get hasFullRegion => selected.length == RegionLevel.values.length;

  @override
  List<Object?> get props =>
      [options, selected, loading, failed, isSaving, isSaved, errorMessage];
}

/// Address form: each chosen region loads the list of the next level.
class AddressFormCubit extends Cubit<AddressFormState> {
  final ICustomerAccountRepository repository;

  AddressFormCubit(this.repository) : super(const AddressFormState());

  Future<void> start() => _load(RegionLevel.province, const {}, const {});

  Future<void> select(RegionLevel level, RegionEntity region) async {
    if (state.selected[level] == region) return;
    bool upTo(RegionLevel other) => other.index <= level.index;
    final options = {
      for (final entry in state.options.entries)
        if (upTo(entry.key)) entry.key: entry.value,
    };
    final selected = {
      for (final entry in state.selected.entries)
        if (upTo(entry.key)) entry.key: entry.value,
      level: region,
    };
    if (level == RegionLevel.ward) {
      emit(AddressFormState(options: options, selected: selected));
      return;
    }
    await _load(RegionLevel.values[level.index + 1], options, selected);
  }

  Future<void> retry() async {
    final level = state.failed;
    if (level != null) await _load(level, state.options, state.selected);
  }

  Future<void> _load(
    RegionLevel level,
    Map<RegionLevel, List<RegionEntity>> options,
    Map<RegionLevel, RegionEntity> selected,
  ) async {
    emit(AddressFormState(options: options, selected: selected, loading: level));
    final parent = level.index == 0 ? null : selected[RegionLevel.values[level.index - 1]];
    final result = await repository.getRegions(level, parentId: parent?.id);
    // Ignore an answer for a region that is no longer selected.
    if (isClosed || state.loading != level || state.selected != selected) return;
    emit(result.fold(
      (failure) => AddressFormState(
        options: options,
        selected: selected,
        failed: level,
        errorMessage: failure.message,
      ),
      (rows) => AddressFormState(options: {...options, level: rows}, selected: selected),
    ));
  }

  Future<void> save(AddressDraftEntity draft) async {
    if (state.isSaving) return;
    final current = state;
    emit(AddressFormState(
      options: current.options,
      selected: current.selected,
      isSaving: true,
    ));
    final result = await repository.createAddress(draft);
    if (isClosed) return;
    emit(AddressFormState(
      options: current.options,
      selected: current.selected,
      isSaved: result.isRight,
      errorMessage: result.fold((failure) => failure.message, (_) => null),
    ));
  }
}
