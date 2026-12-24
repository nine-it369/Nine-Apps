import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/mall_entities.dart';
import '../../domain/usecases/mall_usecases.dart';

enum MallCatalogStatus { idle, loading, loaded, error }

class MallCatalogState extends Equatable {
  final MallCatalogStatus status;
  final MallCatalogQuery query;
  final List<MallProductEntity> items;
  final int total;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;

  const MallCatalogState({
    this.status = MallCatalogStatus.idle,
    this.query = const MallCatalogQuery(),
    this.items = const [],
    this.total = 0,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.errorMessage,
  });

  MallCatalogState copyWith({
    MallCatalogStatus? status,
    MallCatalogQuery? query,
    List<MallProductEntity>? items,
    int? total,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
  }) =>
      MallCatalogState(
        status: status ?? this.status,
        query: query ?? this.query,
        items: items ?? this.items,
        total: total ?? this.total,
        hasMore: hasMore ?? this.hasMore,
        isLoadingMore: isLoadingMore ?? this.isLoadingMore,
        errorMessage: errorMessage,
      );

  @override
  List<Object?> get props =>
      [status, query, items, total, hasMore, isLoadingMore, errorMessage];
}

/// One paged product list whose filter, search and sort run on the backend.
class MallCatalogCubit extends Cubit<MallCatalogState> {
  final GetMallCatalogUseCase getCatalogUseCase;
  int _request = 0;

  MallCatalogCubit(this.getCatalogUseCase) : super(const MallCatalogState());

  /// Continues from a page that is already on screen.
  void seed(MallCatalogQuery query, MallCatalogPage page) {
    _request++;
    emit(MallCatalogState(
      status: MallCatalogStatus.loaded,
      query: query,
      items: page.items,
      total: page.total,
      hasMore: page.hasMore,
    ));
  }

  /// Latest wins: a slower answer to an older filter is dropped.
  Future<void> load(MallCatalogQuery query) async {
    final request = ++_request;
    emit(MallCatalogState(status: MallCatalogStatus.loading, query: query));
    final result = await getCatalogUseCase(query);
    if (isClosed || request != _request) return;
    emit(result.fold(
      (failure) => state.copyWith(
        status: MallCatalogStatus.error,
        errorMessage: failure.message,
      ),
      (page) => state.copyWith(
        status: MallCatalogStatus.loaded,
        items: page.items,
        total: page.total,
        hasMore: page.hasMore,
      ),
    ));
  }

  Future<void> reload() => load(state.query.copyWith(page: 1));

  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoadingMore || state.status != MallCatalogStatus.loaded) return;
    final request = _request;
    final next = state.query.copyWith(page: state.query.page + 1);
    emit(state.copyWith(isLoadingMore: true));
    final result = await getCatalogUseCase(next);
    if (isClosed || request != _request) return;
    emit(result.fold(
      (failure) => state.copyWith(isLoadingMore: false, errorMessage: failure.message),
      (page) {
        final known = {for (final p in state.items) p.id};
        return state.copyWith(
          query: next,
          items: [...state.items, ...page.items.where((p) => !known.contains(p.id))],
          total: page.total,
          hasMore: page.hasMore,
          isLoadingMore: false,
        );
      },
    ));
  }

  void clear() {
    _request++;
    emit(const MallCatalogState());
  }
}
