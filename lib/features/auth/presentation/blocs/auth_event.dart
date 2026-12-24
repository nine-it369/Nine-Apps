import 'package:equatable/equatable.dart';
import '../../domain/entities/whatsapp_verification.dart';

abstract class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => [];
}

/// The auth screens are opened from [channel].
class OpenAuthEvent extends AuthEvent {
  final AuthChannel channel;

  const OpenAuthEvent(this.channel);

  @override
  List<Object?> get props => [channel];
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

/// Opens the registration; the WhatsApp message completes it.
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

/// Asks whether the bot has received the message. Background checks stay silent.
class CheckWhatsappVerificationEvent extends AuthEvent {
  final bool isManual;

  const CheckWhatsappVerificationEvent({this.isManual = false});

  @override
  List<Object?> get props => [isManual];
}

/// Leaves the verification step to use another number.
class CancelVerificationEvent extends AuthEvent {
  const CancelVerificationEvent();
}

class RequestPasswordResetEvent extends AuthEvent {
  final String phone;

  const RequestPasswordResetEvent(this.phone);

  @override
  List<Object?> get props => [phone];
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
