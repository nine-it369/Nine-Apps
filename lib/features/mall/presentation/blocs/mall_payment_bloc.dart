import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/mall_entities.dart';
import '../../domain/usecases/mall_usecases.dart';

abstract class MallPaymentEvent extends Equatable {
  const MallPaymentEvent();

  @override
  List<Object?> get props => [];
}

/// Opens the payment screen. [session] is used when checkout just created it;
/// otherwise the real instructions are fetched (`GET /payments/:orderNumber`).
class StartMallPaymentWatchEvent extends MallPaymentEvent {
  final String orderNumber;
  final MallPaymentSessionEntity? session;

  const StartMallPaymentWatchEvent(this.orderNumber, {this.session});

  @override
  List<Object?> get props => [orderNumber, session];
}

class CheckMallPaymentStatusEvent extends MallPaymentEvent {
  const CheckMallPaymentStatusEvent();
}

class MallPaymentExpiredEvent extends MallPaymentEvent {
  const MallPaymentExpiredEvent();
}

class _MallPaymentStatusPushedEvent extends MallPaymentEvent {
  final MallPaymentStatus status;

  const _MallPaymentStatusPushedEvent(this.status);

  @override
  List<Object?> get props => [status];
}

class _MallPaymentStreamFailedEvent extends MallPaymentEvent {
  final String message;

  const _MallPaymentStreamFailedEvent(this.message);

  @override
  List<Object?> get props => [message];
}

enum MallPaymentLoadStatus { initial, loading, ready, unavailable }

class MallPaymentState extends Equatable {
  final MallPaymentLoadStatus loadStatus;
  final String orderNumber;
  final MallPaymentSessionEntity? session;
  final bool isCheckingStatus;
  final bool isLiveUpdating;
  final String? errorMessage;

  const MallPaymentState({
    this.loadStatus = MallPaymentLoadStatus.initial,
    this.orderNumber = '',
    this.session,
    this.isCheckingStatus = false,
    this.isLiveUpdating = false,
    this.errorMessage,
  });

  MallPaymentStatus get status => session?.status ?? MallPaymentStatus.waiting;

  MallPaymentState copyWith({
    MallPaymentLoadStatus? loadStatus,
    String? orderNumber,
    MallPaymentSessionEntity? session,
    bool? isCheckingStatus,
    bool? isLiveUpdating,
    String? errorMessage,
  }) {
    return MallPaymentState(
      loadStatus: loadStatus ?? this.loadStatus,
      orderNumber: orderNumber ?? this.orderNumber,
      session: session ?? this.session,
      isCheckingStatus: isCheckingStatus ?? this.isCheckingStatus,
      isLiveUpdating: isLiveUpdating ?? this.isLiveUpdating,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props =>
      [loadStatus, orderNumber, session, isCheckingStatus, isLiveUpdating, errorMessage];
}

/// Depends only on use cases (Inward Dependency Rule): instructions via
/// [GetMallPaymentUseCase], live status via [WatchMallPaymentUseCase] (SSE),
/// manual re-check as fallback when the stream is unavailable.
class MallPaymentBloc extends Bloc<MallPaymentEvent, MallPaymentState> {
  final GetMallPaymentUseCase getPaymentUseCase;
  final WatchMallPaymentUseCase watchPaymentUseCase;
  StreamSubscription<MallPaymentStatus>? _sub;

  MallPaymentBloc({
    required this.getPaymentUseCase,
    required this.watchPaymentUseCase,
  }) : super(const MallPaymentState()) {
    on<StartMallPaymentWatchEvent>(_onStart);
    on<CheckMallPaymentStatusEvent>(_onCheck);
    on<MallPaymentExpiredEvent>(_onExpired);
    on<_MallPaymentStatusPushedEvent>(_onPushed);
    on<_MallPaymentStreamFailedEvent>(_onStreamFailed);
  }

  Future<void> _onStart(StartMallPaymentWatchEvent event, Emitter<MallPaymentState> emit) async {
    emit(MallPaymentState(loadStatus: MallPaymentLoadStatus.loading, orderNumber: event.orderNumber));
    var session = event.session;
    if (session == null || !session.hasInstructions) {
      final result = await getPaymentUseCase(event.orderNumber);
      session = result.fold((_) => null, (s) => s);
      if (session == null || !session.hasInstructions) {
        emit(
          state.copyWith(
            loadStatus: MallPaymentLoadStatus.unavailable,
            errorMessage: result.fold(
              (f) => f.message,
              (_) => 'Instruksi pembayaran belum tersedia. Silakan coba lagi.',
            ),
          ),
        );
        return;
      }
    }
    emit(state.copyWith(loadStatus: MallPaymentLoadStatus.ready, session: session, isLiveUpdating: true));

    await _sub?.cancel();
    _sub = watchPaymentUseCase(event.orderNumber).listen(
      (status) => add(_MallPaymentStatusPushedEvent(status)),
      onError: (Object error) => add(
        _MallPaymentStreamFailedEvent(
          error is Failure ? error.message : 'Status pembayaran belum dapat dipantau.',
        ),
      ),
    );
  }

  void _onPushed(_MallPaymentStatusPushedEvent event, Emitter<MallPaymentState> emit) {
    final current = state.session;
    if (current == null) return;
    emit(state.copyWith(session: current.copyWith(status: event.status)));
  }

  void _onStreamFailed(_MallPaymentStreamFailedEvent event, Emitter<MallPaymentState> emit) {
    emit(state.copyWith(isLiveUpdating: false, errorMessage: event.message));
  }

  Future<void> _onCheck(CheckMallPaymentStatusEvent event, Emitter<MallPaymentState> emit) async {
    if (state.orderNumber.isEmpty) return;
    emit(state.copyWith(isCheckingStatus: true));
    final result = await getPaymentUseCase(state.orderNumber);
    result.fold(
      (failure) => emit(state.copyWith(isCheckingStatus: false, errorMessage: failure.message)),
      (fresh) {
        final current = state.session;
        emit(
          state.copyWith(
            isCheckingStatus: false,
            loadStatus: fresh.hasInstructions || current != null
                ? MallPaymentLoadStatus.ready
                : state.loadStatus,
            session: current == null ? fresh : current.copyWith(status: fresh.status),
          ),
        );
      },
    );
  }

  void _onExpired(MallPaymentExpiredEvent event, Emitter<MallPaymentState> emit) {
    final current = state.session;
    if (current == null || current.status != MallPaymentStatus.waiting) return;
    emit(state.copyWith(session: current.copyWith(status: MallPaymentStatus.expired)));
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    watchPaymentUseCase.stop();
    return super.close();
  }
}
