import 'package:equatable/equatable.dart';
import '../../domain/entities/user_entity.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  otpSent,
  passwordResetSent,
  error,
}

class AuthState extends Equatable {
  final AuthStatus status;
  final UserEntity? user;
  final String? errorMessage;
  final String? infoMessage;
  final String? otpPhone;
  final bool rememberDevice;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user,
    this.errorMessage,
    this.infoMessage,
    this.otpPhone,
    this.rememberDevice = true,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserEntity? user,
    bool clearUser = false,
    String? errorMessage,
    String? infoMessage,
    String? otpPhone,
    bool clearOtpPhone = false,
    bool? rememberDevice,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      errorMessage: errorMessage,
      infoMessage: infoMessage,
      otpPhone: clearOtpPhone ? null : (otpPhone ?? this.otpPhone),
      rememberDevice: rememberDevice ?? this.rememberDevice,
    );
  }

  @override
  List<Object?> get props => [
        status,
        user,
        errorMessage,
        infoMessage,
        otpPhone,
        rememberDevice,
      ];
}
