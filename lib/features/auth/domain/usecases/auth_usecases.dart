import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/user_entity.dart';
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

  const RegisterParams({
    required this.name,
    required this.phone,
    required this.password,
    this.email,
  });
}

/// Creates an unverified account and sends the WhatsApp OTP.
class RegisterUseCase implements UseCase<void, RegisterParams> {
  final IAuthRepository repository;

  const RegisterUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(RegisterParams params) => repository.register(
        name: params.name,
        phone: params.phone,
        password: params.password,
        email: params.email,
      );
}

class ResendRegistrationOtpUseCase implements UseCase<void, String> {
  final IAuthRepository repository;

  const ResendRegistrationOtpUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String phone) =>
      repository.resendRegistrationOtp(phone: phone);
}

class VerifyRegistrationParams {
  final String phone;
  final String otpCode;
  final bool rememberDevice;

  const VerifyRegistrationParams({
    required this.phone,
    required this.otpCode,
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
        otpCode: params.otpCode,
        rememberDevice: params.rememberDevice,
      );
}

class RequestPasswordResetUseCase implements UseCase<void, String> {
  final IAuthRepository repository;

  const RequestPasswordResetUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(String identifier) =>
      repository.requestPasswordReset(identifier: identifier);
}

class ConfirmPasswordResetParams {
  final String identifier;
  final String newPassword;
  final String confirmPassword;

  const ConfirmPasswordResetParams({
    required this.identifier,
    required this.newPassword,
    required this.confirmPassword,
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
