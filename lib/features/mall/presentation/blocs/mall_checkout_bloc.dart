import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/mall_entities.dart';
import '../../domain/usecases/mall_usecases.dart';

enum MallCheckoutStatus { initial, loading, ready, needsAddress, submitting, paymentReady, error }

class MallCheckoutState extends Equatable {
  final MallCheckoutStatus status;
  final List<CartItemEntity> items;
  final int? addressId;
  final int? warehouseId;
  final List<MallPaymentMethodEntity> paymentMethods;
  final String? selectedPaymentSlug;
  final MallOrderPreviewEntity? preview;
  final MallShippingOptionEntity? selectedShipping;
  final bool useKoin;
  final int availableKoin;
  final bool isPreviewing;
  final MallPaymentSessionEntity? paymentSession;
  final List<MallAppliedVoucher> vouchers;
  final String? errorMessage;

  const MallCheckoutState({
    this.status = MallCheckoutStatus.initial,
    this.items = const [],
    this.addressId,
    this.warehouseId,
    this.paymentMethods = const [],
    this.selectedPaymentSlug,
    this.preview,
    this.selectedShipping,
    this.useKoin = false,
    this.availableKoin = 0,
    this.isPreviewing = false,
    this.paymentSession,
    this.vouchers = const [],
    this.errorMessage,
  });

  bool get canSubmit =>
      status == MallCheckoutStatus.ready &&
      !isPreviewing &&
      selectedPaymentSlug != null &&
      !exceedsQrisLimit &&
      (preview?.canCheckout ?? false);

  /// QRIS cannot be used above Rp 10.000.000.
  bool get exceedsQrisLimit =>
      (preview?.grandTotal ?? 0) > MallOrderPreviewEntity.qrisMaxAmount &&
      paymentMethods.any((m) => m.slug == selectedPaymentSlug && m.isQris);

  MallCheckoutRequest? get request {
    final address = addressId;
    if (address == null) return null;
    return MallCheckoutRequest(
      items: items,
      addressId: address,
      warehouseId: warehouseId,
      shipping: selectedShipping,
      paymentMethodSlug: selectedPaymentSlug,
      useKoin: useKoin,
      koinUsed: useKoin ? _koinToUse : 0,
      vouchers: vouchers,
    );
  }

  /// The backend caps coin usage (`max_koin_allowed`); never exceed the balance.
  int get _koinToUse {
    final max = preview?.maxKoinAllowed ?? 0;
    return max > 0 && max < availableKoin ? max : availableKoin;
  }

  MallCheckoutState copyWith({
    MallCheckoutStatus? status,
    List<MallPaymentMethodEntity>? paymentMethods,
    String? selectedPaymentSlug,
    MallOrderPreviewEntity? preview,
    MallShippingOptionEntity? selectedShipping,
    bool? useKoin,
    bool? isPreviewing,
    MallPaymentSessionEntity? paymentSession,
    List<MallAppliedVoucher>? vouchers,
    String? errorMessage,
  }) {
    return MallCheckoutState(
      status: status ?? this.status,
      items: items,
      addressId: addressId,
      warehouseId: warehouseId,
      paymentMethods: paymentMethods ?? this.paymentMethods,
      selectedPaymentSlug: selectedPaymentSlug ?? this.selectedPaymentSlug,
      preview: preview ?? this.preview,
      selectedShipping: selectedShipping ?? this.selectedShipping,
      useKoin: useKoin ?? this.useKoin,
      availableKoin: availableKoin,
      isPreviewing: isPreviewing ?? this.isPreviewing,
      paymentSession: paymentSession ?? this.paymentSession,
      vouchers: vouchers ?? this.vouchers,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        items,
        addressId,
        warehouseId,
        paymentMethods,
        selectedPaymentSlug,
        preview,
        selectedShipping,
        useKoin,
        availableKoin,
        isPreviewing,
        paymentSession,
        vouchers,
        errorMessage,
      ];
}

abstract class MallCheckoutEvent extends Equatable {
  const MallCheckoutEvent();

  @override
  List<Object?> get props => [];
}

class StartMallCheckoutEvent extends MallCheckoutEvent {
  final List<CartItemEntity> items;
  final int? addressId;
  final int? warehouseId;
  final int availableKoin;
  final bool useKoin;

  const StartMallCheckoutEvent({
    required this.items,
    required this.addressId,
    this.warehouseId,
    this.availableKoin = 0,
    this.useKoin = false,
  });

  @override
  List<Object?> get props => [items, addressId, warehouseId, availableKoin, useKoin];
}

class SelectMallShippingEvent extends MallCheckoutEvent {
  final MallShippingOptionEntity option;

  const SelectMallShippingEvent(this.option);

  @override
  List<Object?> get props => [option];
}

class SelectMallPaymentMethodEvent extends MallCheckoutEvent {
  final String slug;

  const SelectMallPaymentMethodEvent(this.slug);

  @override
  List<Object?> get props => [slug];
}

class ToggleMallKoinEvent extends MallCheckoutEvent {
  final bool enabled;

  const ToggleMallKoinEvent(this.enabled);

  @override
  List<Object?> get props => [enabled];
}

/// Replaces the voucher of the same kind; the other kind stays.
class ApplyMallVoucherEvent extends MallCheckoutEvent {
  final MallAppliedVoucher voucher;

  const ApplyMallVoucherEvent(this.voucher);

  @override
  List<Object?> get props => [voucher];
}

class RemoveMallVoucherEvent extends MallCheckoutEvent {
  final MallAppliedVoucher voucher;

  const RemoveMallVoucherEvent(this.voucher);

  @override
  List<Object?> get props => [voucher];
}

class SubmitMallCheckoutEvent extends MallCheckoutEvent {
  const SubmitMallCheckoutEvent();
}

/// Checkout driven entirely by the backend: payment methods
/// (`GET /payment-methods`), prices & couriers (`POST /orders/preview`) and
/// order + payment creation. The app never computes totals itself.
class MallCheckoutBloc extends Bloc<MallCheckoutEvent, MallCheckoutState> {
  final GetMallPaymentMethodsUseCase getPaymentMethodsUseCase;
  final PreviewMallOrderUseCase previewOrderUseCase;
  final CreateMallOrderUseCase createOrderUseCase;
  int _previewSeq = 0;

  MallCheckoutBloc({
    required this.getPaymentMethodsUseCase,
    required this.previewOrderUseCase,
    required this.createOrderUseCase,
  }) : super(const MallCheckoutState()) {
    on<StartMallCheckoutEvent>(_onStart);
    on<SelectMallShippingEvent>(_onSelectShipping);
    on<SelectMallPaymentMethodEvent>(_onSelectPayment);
    on<ToggleMallKoinEvent>(_onToggleKoin);
    on<ApplyMallVoucherEvent>(_onApplyVoucher);
    on<RemoveMallVoucherEvent>(_onRemoveVoucher);
    on<SubmitMallCheckoutEvent>(_onSubmit);
  }

  Future<void> _onStart(StartMallCheckoutEvent event, Emitter<MallCheckoutState> emit) async {
    emit(
      MallCheckoutState(
        status: event.addressId == null ? MallCheckoutStatus.needsAddress : MallCheckoutStatus.loading,
        items: event.items,
        addressId: event.addressId,
        warehouseId: event.warehouseId,
        availableKoin: event.availableKoin,
        useKoin: event.useKoin && event.availableKoin > 0,
      ),
    );
    if (event.addressId == null || event.items.isEmpty) return;

    final methods = await getPaymentMethodsUseCase(const NoParams());
    methods.fold(
      (failure) => emit(state.copyWith(status: MallCheckoutStatus.error, errorMessage: failure.message)),
      (list) => emit(
        state.copyWith(
          paymentMethods: list,
          selectedPaymentSlug: list.isNotEmpty ? list.first.slug : null,
        ),
      ),
    );
    if (state.status == MallCheckoutStatus.error) return;
    await _preview(emit);
  }

  Future<void> _onSelectShipping(SelectMallShippingEvent event, Emitter<MallCheckoutState> emit) async {
    emit(state.copyWith(selectedShipping: event.option));
    await _preview(emit);
  }

  void _onSelectPayment(SelectMallPaymentMethodEvent event, Emitter<MallCheckoutState> emit) {
    emit(state.copyWith(selectedPaymentSlug: event.slug));
  }

  Future<void> _onToggleKoin(ToggleMallKoinEvent event, Emitter<MallCheckoutState> emit) async {
    if (state.availableKoin <= 0) return;
    emit(state.copyWith(useKoin: event.enabled));
    await _preview(emit);
  }

  /// A voucher the backend refuses is dropped again, with its reason shown.
  Future<void> _onApplyVoucher(
    ApplyMallVoucherEvent event,
    Emitter<MallCheckoutState> emit,
  ) async {
    final previous = state.vouchers;
    emit(state.copyWith(vouchers: [
      for (final v in previous)
        if (v.isShipping != event.voucher.isShipping) v,
      event.voucher,
    ]));
    await _preview(emit);
    final reason = state.errorMessage;
    if (reason == null) return;
    // A refused code must not cost the customer the voucher it was replacing.
    final wasRefused = !state.vouchers.contains(event.voucher);
    emit(state.copyWith(vouchers: previous));
    if (wasRefused && previous.any((v) => v.isShipping == event.voucher.isShipping)) {
      await _preview(emit);
    }
    emit(state.copyWith(errorMessage: reason));
  }

  Future<void> _onRemoveVoucher(
    RemoveMallVoucherEvent event,
    Emitter<MallCheckoutState> emit,
  ) async {
    emit(state.copyWith(vouchers: [
      for (final v in state.vouchers)
        if (v != event.voucher) v,
    ]));
    await _preview(emit);
  }

  /// Latest-wins: a slower, older preview never overwrites a newer one.
  Future<void> _preview(Emitter<MallCheckoutState> emit) async {
    final request = state.request;
    if (request == null) return;
    final seq = ++_previewSeq;
    emit(state.copyWith(isPreviewing: true));
    final result = await previewOrderUseCase(request);
    if (seq != _previewSeq) return;
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: state.preview == null ? MallCheckoutStatus.error : MallCheckoutStatus.ready,
          isPreviewing: false,
          errorMessage: failure.message,
        ),
      ),
      (preview) => emit(
        state.copyWith(
          status: MallCheckoutStatus.ready,
          preview: preview,
          selectedShipping: preview.selectedShipping,
          isPreviewing: false,
          vouchers: [
            for (final v in state.vouchers)
              if (preview.issueOf(v) == null) v,
          ],
          errorMessage: state.vouchers.map(preview.issueOf).nonNulls.firstOrNull,
        ),
      ),
    );
  }

  Future<void> _onSubmit(SubmitMallCheckoutEvent event, Emitter<MallCheckoutState> emit) async {
    final request = state.request;
    if (!state.canSubmit || request == null) return;
    emit(state.copyWith(status: MallCheckoutStatus.submitting));
    final result = await createOrderUseCase(request);
    result.fold(
      (failure) => emit(state.copyWith(status: MallCheckoutStatus.ready, errorMessage: failure.message)),
      (session) => emit(
        state.copyWith(status: MallCheckoutStatus.paymentReady, paymentSession: session),
      ),
    );
  }
}
