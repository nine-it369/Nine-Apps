import 'package:equatable/equatable.dart';
import '../../domain/entities/user_entity.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  otpSent,
  passwordResetSent,
  passwordResetCompleted,
  error,
}

class AuthState extends Equatable {
  final AuthStatus status;
  final UserEntity? user;
  final String? errorMessage;
  final String? infoMessage;

  /// Phone number waiting for registration OTP verification.
  final String? otpPhone;

  /// Earliest time the registration OTP may be re-sent.
  final DateTime? otpResendAvailableAt;

  /// Identifier (phone or email) carried from Forgot Password to Reset Confirm.
  final String? resetIdentifier;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
    this.infoMessage,
    this.otpPhone,
    this.otpResendAvailableAt,
    this.resetIdentifier,
  });

  bool get isLoading => status == AuthStatus.loading;

  /// Feedback messages are one-shot: they are cleared unless passed again.
  AuthState copyWith({
    AuthStatus? status,
    UserEntity? user,
    bool clearUser = false,
    String? errorMessage,
    String? infoMessage,
    String? otpPhone,
    DateTime? otpResendAvailableAt,
    String? resetIdentifier,
    bool clearOtp = false,
    bool clearResetIdentifier = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      errorMessage: errorMessage,
      infoMessage: infoMessage,
      otpPhone: clearOtp ? null : (otpPhone ?? this.otpPhone),
      otpResendAvailableAt:
          clearOtp ? null : (otpResendAvailableAt ?? this.otpResendAvailableAt),
      resetIdentifier: clearResetIdentifier
          ? null
          : (resetIdentifier ?? this.resetIdentifier),
    );
  }

  @override
  List<Object?> get props => [
        status,
        user,
        errorMessage,
        infoMessage,
        otpPhone,
        otpResendAvailableAt,
        resetIdentifier,
      ];
}
