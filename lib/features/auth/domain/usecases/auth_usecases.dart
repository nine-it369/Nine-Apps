import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/user_entity.dart';
import '../entities/whatsapp_verification.dart';
import '../repositories/i_auth_repository.dart';

class LoginParams {
  final String phone;
  final String password;
  final bool rememberDevice;

  const LoginParams({
    required this.phone,
    required this.password,
    required this.rememberDevice,
  });
}

class LoginUseCase implements UseCase<UserEntity, LoginParams> {
  final IAuthRepository repository;

  const LoginUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(LoginParams params) => repository.login(
        phone: params.phone,
        password: params.password,
        rememberDevice: params.rememberDevice,
      );
}

class RegisterParams {
  final String name;
  final String phone;
  final String password;
  final String? email;
  final AuthChannel channel;

  const RegisterParams({
    required this.name,
    required this.phone,
    required this.password,
    this.email,
    required this.channel,
  });
}

/// Opens a registration that is completed by messaging the WhatsApp bot. Returns the
/// verification token.
class RegisterUseCase implements UseCase<String, RegisterParams> {
  final IAuthRepository repository;

  const RegisterUseCase(this.repository);

  @override
  Future<Either<Failure, String>> call(RegisterParams params) => repository.register(
        name: params.name,
        phone: params.phone,
        password: params.password,
        email: params.email,
        channel: params.channel,
      );
}

/// Phone number together with the channel that verifies it.
class VerificationParams {
  final String phone;
  final AuthChannel channel;

  const VerificationParams({required this.phone, required this.channel});
}

class CheckWhatsappVerificationUseCase
    implements UseCase<WhatsappVerificationStatus, VerificationParams> {
  final IAuthRepository repository;

  const CheckWhatsappVerificationUseCase(this.repository);

  @override
  Future<Either<Failure, WhatsappVerificationStatus>> call(VerificationParams params) =>
      repository.checkVerification(phone: params.phone, channel: params.channel);
}

class VerifyRegistrationParams {
  final String phone;
  final String verificationToken;
  final AuthChannel channel;
  final bool rememberDevice;

  const VerifyRegistrationParams({
    required this.phone,
    required this.verificationToken,
    required this.channel,
    required this.rememberDevice,
  });
}

class VerifyRegistrationUseCase implements UseCase<UserEntity, VerifyRegistrationParams> {
  final IAuthRepository repository;

  const VerifyRegistrationUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(VerifyRegistrationParams params) =>
      repository.verifyRegistration(
        phone: params.phone,
        verificationToken: params.verificationToken,
        channel: params.channel,
        rememberDevice: params.rememberDevice,
      );
}

class RequestPasswordResetUseCase implements UseCase<void, VerificationParams> {
  final IAuthRepository repository;

  const RequestPasswordResetUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(VerificationParams params) =>
      repository.requestPasswordReset(identifier: params.phone, channel: params.channel);
}

class ConfirmPasswordResetParams {
  final String identifier;
  final String newPassword;
  final String confirmPassword;
  final AuthChannel channel;

  const ConfirmPasswordResetParams({
    required this.identifier,
    required this.newPassword,
    required this.confirmPassword,
    required this.channel,
  });
}

class ConfirmPasswordResetUseCase implements UseCase<void, ConfirmPasswordResetParams> {
  final IAuthRepository repository;

  const ConfirmPasswordResetUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(ConfirmPasswordResetParams params) =>
      repository.confirmPasswordReset(
        identifier: params.identifier,
        newPassword: params.newPassword,
        confirmPassword: params.confirmPassword,
        channel: params.channel,
      );
}

class GetCurrentUserUseCase implements UseCase<UserEntity?, NoParams> {
  final IAuthRepository repository;

  const GetCurrentUserUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity?>> call(NoParams params) => repository.getCurrentUser();
}

class LogoutUseCase implements UseCase<void, NoParams> {
  final IAuthRepository repository;

  const LogoutUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) => repository.logout();
}
