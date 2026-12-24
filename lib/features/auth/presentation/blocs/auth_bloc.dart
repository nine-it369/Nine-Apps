import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/entities/whatsapp_verification.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final CheckWhatsappVerificationUseCase checkVerificationUseCase;
  final VerifyRegistrationUseCase verifyRegistrationUseCase;
  final RequestPasswordResetUseCase requestPasswordResetUseCase;
  final ConfirmPasswordResetUseCase confirmPasswordResetUseCase;
  final GetCurrentUserUseCase getCurrentUserUseCase;
  final LogoutUseCase logoutUseCase;

  bool _isChecking = false;

  /// Opens the session once WhatsApp has confirmed the number. Holds the password or
  /// the verification token, so it lives only here and never in [AuthState].
  Future<Either<Failure, UserEntity>> Function()? _openSession;

  AuthBloc({
    required this.loginUseCase,
    required this.registerUseCase,
    required this.checkVerificationUseCase,
    required this.verifyRegistrationUseCase,
    required this.requestPasswordResetUseCase,
    required this.confirmPasswordResetUseCase,
    required this.getCurrentUserUseCase,
    required this.logoutUseCase,
  }) : super(const AuthState()) {
    on<OpenAuthEvent>((event, emit) {
      // A verification started on the other channel cannot be finished here.
      final isOtherChannel = event.channel != state.channel;
      if (isOtherChannel) _openSession = null;
      emit(state.copyWith(
        channel: event.channel,
        clearPending: isOtherChannel,
        clearResetIdentifier: isOtherChannel,
      ));
    });
    on<CheckAuthSessionEvent>(_onCheckSession);
    on<LoginWithPhonePasswordEvent>(_onLogin);
    on<RegisterCustomerEvent>(_onRegister);
    on<CheckWhatsappVerificationEvent>(_onCheckVerification);
    on<CancelVerificationEvent>((event, emit) {
      _openSession = null;
      emit(state.copyWith(status: AuthStatus.unauthenticated, clearPending: true));
    });
    on<RequestPasswordResetEvent>(_onRequestPasswordReset);
    on<ConfirmPasswordResetEvent>(_onConfirmPasswordReset);
    on<ClearAuthFeedbackEvent>(_onClearFeedback);
    on<LogoutEvent>(_onLogout);
  }

  AuthState _failed(Failure failure) =>
      state.copyWith(status: AuthStatus.error, errorMessage: failure.message);

  AuthState _signedIn(UserEntity user) {
    _openSession = null;
    return state.copyWith(status: AuthStatus.authenticated, user: user, clearPending: true);
  }

  Future<void> _onCheckSession(CheckAuthSessionEvent event, Emitter<AuthState> emit) async {
    emit(state.copyWith(status: AuthStatus.loading));
    final result = await getCurrentUserUseCase(const NoParams());
    emit(result.fold(
      (failure) => state.copyWith(status: AuthStatus.unauthenticated, errorMessage: failure.message),
      (user) => user == null
          ? state.copyWith(status: AuthStatus.unauthenticated, clearUser: true)
          : state.copyWith(status: AuthStatus.authenticated, user: user),
    ));
  }

  Future<void> _onLogin(LoginWithPhonePasswordEvent event, Emitter<AuthState> emit) async {
    emit(state.copyWith(status: AuthStatus.loading));
    final params = LoginParams(
      phone: event.phone,
      password: event.password,
      rememberDevice: event.rememberDevice,
    );
    final result = await loginUseCase(params);
    final user = result.fold((_) => null, (u) => u);
    if (user == null || user.isVerified) {
      emit(result.fold(_failed, _signedIn));
      return;
    }
    // The website also asks for the WhatsApp message first.
    await logoutUseCase(const NoParams());
    _openSession = () => loginUseCase(params);
    emit(_awaiting(event.phone, VerificationPurpose.login));
  }

  AuthState _awaiting(String phone, VerificationPurpose purpose) => state.copyWith(
        status: AuthStatus.awaitingWhatsapp,
        pending: PendingVerification(phone, purpose),
      );

  Future<void> _onRegister(RegisterCustomerEvent event, Emitter<AuthState> emit) async {
    final channel = state.channel;
    emit(state.copyWith(status: AuthStatus.loading));
    final result = await registerUseCase(RegisterParams(
      name: event.name,
      phone: event.phone,
      password: event.password,
      email: event.email,
      channel: channel,
    ));
    emit(result.fold(
      _failed,
      (verificationToken) {
        _openSession = () => verifyRegistrationUseCase(VerifyRegistrationParams(
              phone: event.phone,
              verificationToken: verificationToken,
              channel: channel,
              rememberDevice: true,
            ));
        return _awaiting(event.phone, VerificationPurpose.register);
      },
    ));
  }

  Future<void> _onCheckVerification(
    CheckWhatsappVerificationEvent event,
    Emitter<AuthState> emit,
  ) async {
    final pending = state.pending;
    final channel = state.channel;
    if (pending == null || _isChecking) return;
    _isChecking = true;
    try {
      if (event.isManual) emit(state.copyWith(status: AuthStatus.loading));
      final result = await checkVerificationUseCase(
        VerificationParams(phone: pending.phone, channel: channel),
      );
      if (state.pending != pending || state.channel != channel) return; // Cancelled while checking.

      final isConfirmed = result.fold((_) => false, (s) => s.confirms(pending.purpose));
      if (!isConfirmed) {
        if (event.isManual) {
          emit(state.copyWith(
            status: AuthStatus.awaitingWhatsapp,
            errorMessage: result.fold(
              (failure) => failure.message,
              (_) => 'Pesan belum kami terima. Pastikan Anda sudah menekan Kirim di WhatsApp.',
            ),
          ));
        }
        return;
      }

      if (pending.purpose == VerificationPurpose.passwordReset) {
        emit(state.copyWith(
          status: AuthStatus.passwordResetVerified,
          resetIdentifier: pending.phone,
          clearPending: true,
        ));
        return;
      }
      final openSession = _openSession;
      if (openSession == null) return;
      emit(state.copyWith(status: AuthStatus.loading));
      final session = await openSession();
      emit(session.fold(
        (failure) => state.copyWith(
          status: AuthStatus.awaitingWhatsapp,
          errorMessage: failure.message,
        ),
        _signedIn,
      ));
    } finally {
      _isChecking = false;
    }
  }

  Future<void> _onRequestPasswordReset(
    RequestPasswordResetEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading));
    final result = await requestPasswordResetUseCase(
      VerificationParams(phone: event.phone, channel: state.channel),
    );
    emit(result.fold(
      _failed,
      (_) => _awaiting(event.phone, VerificationPurpose.passwordReset),
    ));
  }

  Future<void> _onConfirmPasswordReset(
    ConfirmPasswordResetEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading));
    final result = await confirmPasswordResetUseCase(ConfirmPasswordResetParams(
      identifier: event.identifier,
      newPassword: event.newPassword,
      confirmPassword: event.confirmPassword,
      channel: state.channel,
    ));
    emit(result.fold(
      _failed,
      (_) => state.copyWith(
        status: AuthStatus.passwordResetCompleted,
        clearResetIdentifier: true,
        infoMessage: 'Password baru berhasil disimpan. Silakan masuk kembali.',
      ),
    ));
  }

  void _onClearFeedback(ClearAuthFeedbackEvent event, Emitter<AuthState> emit) {
    final AuthStatus status;
    if (state.user != null) {
      status = AuthStatus.authenticated;
    } else if (state.pending != null) {
      status = AuthStatus.awaitingWhatsapp;
    } else {
      status = AuthStatus.unauthenticated;
    }
    emit(state.copyWith(status: status));
  }

  Future<void> _onLogout(LogoutEvent event, Emitter<AuthState> emit) async {
    await logoutUseCase(const NoParams());
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }
}
