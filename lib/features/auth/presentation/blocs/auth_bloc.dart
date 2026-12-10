import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  /// Minimum wait before the registration OTP can be re-sent.
  static const Duration otpResendCooldown = Duration(seconds: 60);

  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final ResendRegistrationOtpUseCase resendRegistrationOtpUseCase;
  final VerifyRegistrationUseCase verifyRegistrationUseCase;
  final RequestPasswordResetUseCase requestPasswordResetUseCase;
  final ConfirmPasswordResetUseCase confirmPasswordResetUseCase;
  final GetCurrentUserUseCase getCurrentUserUseCase;
  final LogoutUseCase logoutUseCase;
  final DateTime Function() _now;

  AuthBloc({
    required this.loginUseCase,
    required this.registerUseCase,
    required this.resendRegistrationOtpUseCase,
    required this.verifyRegistrationUseCase,
    required this.requestPasswordResetUseCase,
    required this.confirmPasswordResetUseCase,
    required this.getCurrentUserUseCase,
    required this.logoutUseCase,
    DateTime Function()? now,
  })  : _now = now ?? DateTime.now,
        super(const AuthState()) {
    on<CheckAuthSessionEvent>(_onCheckSession);
    on<LoginWithPhonePasswordEvent>(_onLogin);
    on<RegisterCustomerEvent>(_onRegister);
    on<ResendRegistrationOtpEvent>(_onResendOtp);
    on<VerifyRegistrationOtpEvent>(_onVerifyOtp);
    on<CancelPendingRegistrationEvent>(
      (event, emit) => emit(state.copyWith(status: AuthStatus.unauthenticated, clearOtp: true)),
    );
    on<RequestPasswordResetEvent>(_onRequestPasswordReset);
    on<ConfirmPasswordResetEvent>(_onConfirmPasswordReset);
    on<ClearAuthFeedbackEvent>(_onClearFeedback);
    on<LogoutEvent>(_onLogout);
  }

  AuthState _failed(Failure failure) =>
      state.copyWith(status: AuthStatus.error, errorMessage: failure.message);

  AuthState _signedIn(UserEntity user) =>
      state.copyWith(status: AuthStatus.authenticated, user: user, clearOtp: true);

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
    final result = await loginUseCase(LoginParams(
      phone: event.phone,
      password: event.password,
      rememberDevice: event.rememberDevice,
    ));
    emit(result.fold(_failed, _signedIn));
  }

  Future<void> _onRegister(RegisterCustomerEvent event, Emitter<AuthState> emit) async {
    emit(state.copyWith(status: AuthStatus.loading));
    final result = await registerUseCase(RegisterParams(
      name: event.name,
      phone: event.phone,
      password: event.password,
      email: event.email,
    ));
    emit(result.fold(
      _failed,
      (_) => state.copyWith(
        status: AuthStatus.otpSent,
        otpPhone: event.phone,
        otpResendAvailableAt: _now().add(otpResendCooldown),
        infoMessage: 'Kode OTP telah dikirim ke WhatsApp ${event.phone}.',
      ),
    ));
  }

  Future<void> _onResendOtp(ResendRegistrationOtpEvent event, Emitter<AuthState> emit) async {
    final phone = state.otpPhone;
    final availableAt = state.otpResendAvailableAt;
    if (phone == null) return;
    if (availableAt != null && _now().isBefore(availableAt)) {
      final wait = availableAt.difference(_now()).inSeconds + 1;
      emit(state.copyWith(errorMessage: 'Tunggu $wait detik sebelum mengirim ulang kode OTP.'));
      return;
    }

    emit(state.copyWith(status: AuthStatus.loading));
    final result = await resendRegistrationOtpUseCase(phone);
    emit(result.fold(
      _failed,
      (_) => state.copyWith(
        status: AuthStatus.otpSent,
        otpResendAvailableAt: _now().add(otpResendCooldown),
        infoMessage: 'Kode OTP baru telah dikirim ke WhatsApp $phone.',
      ),
    ));
  }

  Future<void> _onVerifyOtp(VerifyRegistrationOtpEvent event, Emitter<AuthState> emit) async {
    final phone = state.otpPhone;
    if (phone == null) return;

    emit(state.copyWith(status: AuthStatus.loading));
    final result = await verifyRegistrationUseCase(VerifyRegistrationParams(
      phone: phone,
      otpCode: event.otpCode,
      rememberDevice: event.rememberDevice,
    ));
    emit(result.fold(_failed, _signedIn));
  }

  Future<void> _onRequestPasswordReset(
    RequestPasswordResetEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading));
    final result = await requestPasswordResetUseCase(event.identifier);
    emit(result.fold(
      _failed,
      (_) => state.copyWith(
        status: AuthStatus.passwordResetSent,
        resetIdentifier: event.identifier,
        infoMessage: 'Permintaan reset password terkirim. Silakan konfirmasi lewat WhatsApp.',
      ),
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
    } else if (state.otpPhone != null) {
      status = AuthStatus.otpSent;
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
