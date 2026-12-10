import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/usecases/auth_usecases.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final LoginUseCase loginUseCase;
  final RegisterUseCase registerUseCase;
  final RequestWhatsAppOtpUseCase requestWhatsAppOtpUseCase;
  final VerifyWhatsAppOtpUseCase verifyWhatsAppOtpUseCase;
  final LoginWithGoogleUseCase loginWithGoogleUseCase;
  final RequestPasswordResetUseCase requestPasswordResetUseCase;
  final GetCurrentUserUseCase getCurrentUserUseCase;
  final LogoutUseCase logoutUseCase;

  AuthBloc({
    required this.loginUseCase,
    required this.registerUseCase,
    required this.requestWhatsAppOtpUseCase,
    required this.verifyWhatsAppOtpUseCase,
    required this.loginWithGoogleUseCase,
    required this.requestPasswordResetUseCase,
    required this.getCurrentUserUseCase,
    required this.logoutUseCase,
  }) : super(const AuthState()) {
    on<CheckAuthSessionEvent>(_onCheckSession);
    on<LoginWithPhonePasswordEvent>(_onLogin);
    on<RequestWhatsAppOtpEvent>(_onRequestOtp);
    on<VerifyWhatsAppOtpEvent>(_onVerifyOtp);
    on<LoginWithGoogleEvent>(_onLoginGoogle);
    on<RegisterCustomerEvent>(_onRegister);
    on<RequestPasswordResetEvent>(_onRequestPasswordReset);
    on<ClearAuthFeedbackEvent>(_onClearFeedback);
    on<LogoutEvent>(_onLogout);
  }

  Future<void> _onCheckSession(
    CheckAuthSessionEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading));
    final result = await getCurrentUserUseCase(const NoParams());
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AuthStatus.unauthenticated,
          errorMessage: failure.message,
        ),
      ),
      (user) {
        if (user != null) {
          emit(
            state.copyWith(
              status: AuthStatus.authenticated,
              user: user,
            ),
          );
        } else {
          emit(state.copyWith(status: AuthStatus.unauthenticated));
        }
      },
    );
  }

  Future<void> _onLogin(
    LoginWithPhonePasswordEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        status: AuthStatus.loading,
        rememberDevice: event.rememberDevice,
      ),
    );
    final result = await loginUseCase(
      LoginParams(
        phone: event.phone,
        password: event.password,
        rememberDevice: event.rememberDevice,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AuthStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (user) => emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
          clearOtpPhone: true,
        ),
      ),
    );
  }

  Future<void> _onRequestOtp(
    RequestWhatsAppOtpEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading));
    final result = await requestWhatsAppOtpUseCase(event.phone);
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AuthStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (message) => emit(
        state.copyWith(
          status: AuthStatus.otpSent,
          otpPhone: event.phone,
          infoMessage: message,
        ),
      ),
    );
  }

  Future<void> _onVerifyOtp(
    VerifyWhatsAppOtpEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(
      state.copyWith(
        status: AuthStatus.loading,
        rememberDevice: event.rememberDevice,
      ),
    );
    final result = await verifyWhatsAppOtpUseCase(
      VerifyOtpParams(
        phone: event.phone,
        otpCode: event.otpCode,
        rememberDevice: event.rememberDevice,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AuthStatus.error,
          errorMessage: failure.message,
          otpPhone: event.phone,
        ),
      ),
      (user) => emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
          clearOtpPhone: true,
        ),
      ),
    );
  }

  Future<void> _onLoginGoogle(
    LoginWithGoogleEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading));
    final result = await loginWithGoogleUseCase(
      GoogleSignInParams(
        email: event.email,
        displayName: event.displayName,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AuthStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (user) => emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
          clearOtpPhone: true,
        ),
      ),
    );
  }

  Future<void> _onRegister(
    RegisterCustomerEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading));
    final result = await registerUseCase(
      RegisterParams(
        name: event.name,
        phone: event.phone,
        password: event.password,
        email: event.email,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AuthStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (user) => emit(
        state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
          clearOtpPhone: true,
        ),
      ),
    );
  }

  Future<void> _onRequestPasswordReset(
    RequestPasswordResetEvent event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading));
    final result = await requestPasswordResetUseCase(
      PasswordResetParams(
        identifier: event.identifier,
        channel: event.channel,
      ),
    );
    result.fold(
      (failure) => emit(
        state.copyWith(
          status: AuthStatus.error,
          errorMessage: failure.message,
        ),
      ),
      (message) => emit(
        state.copyWith(
          status: AuthStatus.passwordResetSent,
          infoMessage: message,
        ),
      ),
    );
  }

  void _onClearFeedback(
    ClearAuthFeedbackEvent event,
    Emitter<AuthState> emit,
  ) {
    emit(
      state.copyWith(
        status: state.user != null ? AuthStatus.authenticated : AuthStatus.unauthenticated,
        errorMessage: null,
        infoMessage: null,
      ),
    );
  }

  Future<void> _onLogout(
    LogoutEvent event,
    Emitter<AuthState> emit,
  ) async {
    await logoutUseCase(const NoParams());
    emit(const AuthState(status: AuthStatus.unauthenticated, user: null));
  }
}
