import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

class CheckAuthSessionEvent extends AuthEvent {
  const CheckAuthSessionEvent();
}

class LoginWithPhonePasswordEvent extends AuthEvent {
  final String phone;
  final String password;
  final bool rememberDevice;

  const LoginWithPhonePasswordEvent({
    required this.phone,
    required this.password,
    this.rememberDevice = true,
  });

  @override
  List<Object?> get props => [phone, password, rememberDevice];
}

/// Step 1 of registration: create the account and send the WhatsApp OTP.
class RegisterCustomerEvent extends AuthEvent {
  final String name;
  final String phone;
  final String password;
  final String? email;

  const RegisterCustomerEvent({
    required this.name,
    required this.phone,
    required this.password,
    this.email,
  });

  @override
  List<Object?> get props => [name, phone, password, email];
}

/// Re-sends the registration OTP to the pending phone number.
class ResendRegistrationOtpEvent extends AuthEvent {
  const ResendRegistrationOtpEvent();
}

/// Step 2 of registration: verify the OTP and sign in.
class VerifyRegistrationOtpEvent extends AuthEvent {
  final String otpCode;
  final bool rememberDevice;

  const VerifyRegistrationOtpEvent({
    required this.otpCode,
    this.rememberDevice = true,
  });

  @override
  List<Object?> get props => [otpCode, rememberDevice];
}

/// Leaves the OTP step to correct the registration data.
class CancelPendingRegistrationEvent extends AuthEvent {
  const CancelPendingRegistrationEvent();
}

class RequestPasswordResetEvent extends AuthEvent {
  final String identifier;

  const RequestPasswordResetEvent(this.identifier);

  @override
  List<Object?> get props => [identifier];
}

class ConfirmPasswordResetEvent extends AuthEvent {
  final String identifier;
  final String newPassword;
  final String confirmPassword;

  const ConfirmPasswordResetEvent({
    required this.identifier,
    required this.newPassword,
    required this.confirmPassword,
  });

  @override
  List<Object?> get props => [identifier, newPassword, confirmPassword];
}

class ClearAuthFeedbackEvent extends AuthEvent {
  const ClearAuthFeedbackEvent();
}

class LogoutEvent extends AuthEvent {
  const LogoutEvent();
}
