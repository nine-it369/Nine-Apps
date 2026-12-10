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

class RequestWhatsAppOtpEvent extends AuthEvent {
  final String phone;

  const RequestWhatsAppOtpEvent({required this.phone});

  @override
  List<Object?> get props => [phone];
}

class VerifyWhatsAppOtpEvent extends AuthEvent {
  final String phone;
  final String otpCode;
  final bool rememberDevice;

  const VerifyWhatsAppOtpEvent({
    required this.phone,
    required this.otpCode,
    this.rememberDevice = true,
  });

  @override
  List<Object?> get props => [phone, otpCode, rememberDevice];
}

class LoginWithGoogleEvent extends AuthEvent {
  final String email;
  final String displayName;

  const LoginWithGoogleEvent({
    required this.email,
    required this.displayName,
  });

  @override
  List<Object?> get props => [email, displayName];
}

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

class RequestPasswordResetEvent extends AuthEvent {
  final String identifier;
  final String channel;

  const RequestPasswordResetEvent({
    required this.identifier,
    required this.channel,
  });

  @override
  List<Object?> get props => [identifier, channel];
}

class ClearAuthFeedbackEvent extends AuthEvent {
  const ClearAuthFeedbackEvent();
}

class LogoutEvent extends AuthEvent {
  const LogoutEvent();
}
