import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/user_entity.dart';
import '../repositories/i_auth_repository.dart';

class LoginUseCase implements UseCase<UserEntity, LoginParams> {
  final IAuthRepository repository;

  LoginUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(LoginParams params) {
    return repository.login(
      phone: params.phone,
      password: params.password,
      rememberDevice: params.rememberDevice,
    );
  }
}

class LoginParams {
  final String phone;
  final String password;
  final bool rememberDevice;

  const LoginParams({
    required this.phone,
    required this.password,
    this.rememberDevice = true,
  });
}

class RegisterUseCase implements UseCase<UserEntity, RegisterParams> {
  final IAuthRepository repository;

  RegisterUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(RegisterParams params) {
    return repository.register(
      name: params.name,
      phone: params.phone,
      password: params.password,
      email: params.email,
    );
  }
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

class RequestWhatsAppOtpUseCase implements UseCase<String, String> {
  final IAuthRepository repository;

  RequestWhatsAppOtpUseCase(this.repository);

  @override
  Future<Either<Failure, String>> call(String phone) {
    return repository.requestWhatsAppOtp(phone: phone);
  }
}

class VerifyWhatsAppOtpUseCase implements UseCase<UserEntity, VerifyOtpParams> {
  final IAuthRepository repository;

  VerifyWhatsAppOtpUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(VerifyOtpParams params) {
    return repository.verifyWhatsAppOtp(
      phone: params.phone,
      otpCode: params.otpCode,
      rememberDevice: params.rememberDevice,
    );
  }
}

class VerifyOtpParams {
  final String phone;
  final String otpCode;
  final bool rememberDevice;

  const VerifyOtpParams({
    required this.phone,
    required this.otpCode,
    this.rememberDevice = true,
  });
}

class LoginWithGoogleUseCase implements UseCase<UserEntity, GoogleSignInParams> {
  final IAuthRepository repository;

  LoginWithGoogleUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity>> call(GoogleSignInParams params) {
    return repository.loginWithGoogle(
      email: params.email,
      displayName: params.displayName,
    );
  }
}

class GoogleSignInParams {
  final String email;
  final String displayName;

  const GoogleSignInParams({
    required this.email,
    required this.displayName,
  });
}

class RequestPasswordResetUseCase
    implements UseCase<String, PasswordResetParams> {
  final IAuthRepository repository;

  RequestPasswordResetUseCase(this.repository);

  @override
  Future<Either<Failure, String>> call(PasswordResetParams params) {
    return repository.requestPasswordReset(
      identifier: params.identifier,
      channel: params.channel,
    );
  }
}

class PasswordResetParams {
  final String identifier;
  final String channel;

  const PasswordResetParams({
    required this.identifier,
    required this.channel,
  });
}

class GetCurrentUserUseCase implements UseCase<UserEntity?, NoParams> {
  final IAuthRepository repository;

  GetCurrentUserUseCase(this.repository);

  @override
  Future<Either<Failure, UserEntity?>> call(NoParams params) {
    return repository.getCurrentUser();
  }
}

class LogoutUseCase implements UseCase<void, NoParams> {
  final IAuthRepository repository;

  LogoutUseCase(this.repository);

  @override
  Future<Either<Failure, void>> call(NoParams params) {
    return repository.logout();
  }
}
