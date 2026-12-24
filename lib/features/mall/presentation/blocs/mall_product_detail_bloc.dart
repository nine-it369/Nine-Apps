import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/mall_entities.dart';
import '../../domain/usecases/mall_usecases.dart';

enum MallProductDetailStatus { initial, loading, loaded, error }

abstract class MallProductDetailEvent extends Equatable {
  const MallProductDetailEvent();

  @override
  List<Object?> get props => [];
}

class LoadMallProductDetailEvent extends MallProductDetailEvent {
  final int productId;
  final int? warehouseId;
  final MallProductEntity? initialProduct;

  const LoadMallProductDetailEvent({
    required this.productId,
    this.warehouseId,
    this.initialProduct,
  });

  @override
  List<Object?> get props => [productId, warehouseId, initialProduct];
}

class SelectProductVariantEvent extends MallProductDetailEvent {
  final int variantIndex;

  const SelectProductVariantEvent(this.variantIndex);

  @override
  List<Object?> get props => [variantIndex];
}

class ChangeProductQuantityEvent extends MallProductDetailEvent {
  final int quantity;

  const ChangeProductQuantityEvent(this.quantity);

  @override
  List<Object?> get props => [quantity];
}

class SelectProductPhotoEvent extends MallProductDetailEvent {
  final int photoIndex;

  const SelectProductPhotoEvent(this.photoIndex);

  @override
  List<Object?> get props => [photoIndex];
}

class MallProductDetailState extends Equatable {
  final MallProductDetailStatus status;
  final MallProductEntity? product;
  final List<MallProductReviewEntity> reviews;
  final int selectedVariantIndex;
  final int selectedPhotoIndex;
  final int quantity;
  final String? errorMessage;

  const MallProductDetailState({
    this.status = MallProductDetailStatus.initial,
    this.product,
    this.reviews = const [],
    this.selectedVariantIndex = 0,
    this.selectedPhotoIndex = 0,
    this.quantity = 1,
    this.errorMessage,
  });

  MallProductVariantOptionEntity? get selectedVariant {
    final variants = product?.variants ?? const [];
    if (variants.isEmpty) return null;
    final idx = selectedVariantIndex.clamp(0, variants.length - 1);
    return variants[idx];
  }

  int get activePrice =>
      selectedVariant?.effectivePrice ?? product?.effectivePrice ?? 0;

  int get activeOriginalPrice =>
      selectedVariant?.price ?? product?.price ?? 0;

  /// Photos of the chosen variant come first.
  List<String> get gallery {
    final photos = product?.resolvedGalleryUrls ?? const <String>[];
    final own = selectedVariant?.imageUrl ?? '';
    return own.isEmpty ? photos : [own, ...photos.where((p) => p != own)];
  }

  int activeStock(int? warehouseId) {
    final variant = selectedVariant;
    if (variant != null) return variant.stock;
    return product?.stockForWarehouse(warehouseId) ?? 0;
  }

  MallProductDetailState copyWith({
    MallProductDetailStatus? status,
    MallProductEntity? product,
    List<MallProductReviewEntity>? reviews,
    int? selectedVariantIndex,
    int? selectedPhotoIndex,
    int? quantity,
    String? errorMessage,
  }) {
    return MallProductDetailState(
      status: status ?? this.status,
      product: product ?? this.product,
      reviews: reviews ?? this.reviews,
      selectedVariantIndex: selectedVariantIndex ?? this.selectedVariantIndex,
      selectedPhotoIndex: selectedPhotoIndex ?? this.selectedPhotoIndex,
      quantity: quantity ?? this.quantity,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        product,
        reviews,
        selectedVariantIndex,
        selectedPhotoIndex,
        quantity,
        errorMessage,
      ];
}

class MallProductDetailBloc
    extends Bloc<MallProductDetailEvent, MallProductDetailState> {
  final GetMallProductDetailUseCase getDetailUseCase;
  final GetMallProductReviewsUseCase getReviewsUseCase;
  bool _hasPicked = false;

  MallProductDetailBloc({
    required this.getDetailUseCase,
    required this.getReviewsUseCase,
  }) : super(const MallProductDetailState()) {
    on<LoadMallProductDetailEvent>(_onLoad);
    on<SelectProductVariantEvent>(_onSelectVariant);
    on<ChangeProductQuantityEvent>(_onChangeQuantity);
    on<SelectProductPhotoEvent>(_onSelectPhoto);
  }

  Future<void> _onLoad(
    LoadMallProductDetailEvent event,
    Emitter<MallProductDetailState> emit,
  ) async {
    final shown = event.initialProduct ?? state.product;
    emit(state.copyWith(
      status: shown != null
          ? MallProductDetailStatus.loaded
          : MallProductDetailStatus.loading,
      product: shown,
      selectedVariantIndex: _variantIndex(shown),
    ));

    final detailResult = await getDetailUseCase(
      GetMallProductDetailParams(
        productId: event.productId,
        warehouseId: event.warehouseId,
      ),
    );

    await detailResult.fold(
      (failure) async {
        if (shown != null) {
          final reviews = await _loadReviews(shown.slug);
          emit(state.copyWith(
            status: MallProductDetailStatus.loaded,
            reviews: reviews,
          ));
          return;
        }
        emit(state.copyWith(
          status: MallProductDetailStatus.error,
          errorMessage: failure.message,
        ));
      },
      (product) async {
        final reviews = await _loadReviews(product.slug);
        emit(state.copyWith(
          status: MallProductDetailStatus.loaded,
          product: product,
          reviews: reviews,
          selectedVariantIndex: _variantIndex(product),
        ));
      },
    );
  }

  /// Keeps the customer's choice; otherwise starts at the first variant in stock.
  int _variantIndex(MallProductEntity? next) {
    final variants = next?.variants ?? const [];
    final picked = _hasPicked ? state.selectedVariant?.id : null;
    final keep = variants.indexWhere((v) => v.id == picked);
    if (keep >= 0) return keep;
    final inStock = variants.indexWhere((v) => v.stock > 0);
    return inStock >= 0 ? inStock : 0;
  }

  Future<List<MallProductReviewEntity>> _loadReviews(String slug) async {
    if (slug.trim().isEmpty) return const [];
    final result = await getReviewsUseCase(slug);
    return result.fold((_) => const [], (list) => list);
  }

  void _onSelectVariant(
    SelectProductVariantEvent event,
    Emitter<MallProductDetailState> emit,
  ) {
    _hasPicked = true;
    emit(state.copyWith(selectedVariantIndex: event.variantIndex));
  }

  void _onChangeQuantity(
    ChangeProductQuantityEvent event,
    Emitter<MallProductDetailState> emit,
  ) {
    emit(state.copyWith(quantity: event.quantity.clamp(1, 99)));
  }

  void _onSelectPhoto(
    SelectProductPhotoEvent event,
    Emitter<MallProductDetailState> emit,
  ) {
    emit(state.copyWith(selectedPhotoIndex: event.photoIndex));
  }
}
