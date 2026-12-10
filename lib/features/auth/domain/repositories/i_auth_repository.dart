import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/user_entity.dart';

abstract class IAuthRepository {
  Future<Either<Failure, UserEntity>> login({
    required String phone,
    required String password,
    required bool rememberDevice,
  });

  /// Creates an unverified account and sends a WhatsApp OTP to [phone].
  Future<Either<Failure, void>> register({
    required String name,
    required String phone,
    required String password,
    String? email,
  });

  /// Re-sends the registration OTP.
  Future<Either<Failure, void>> resendRegistrationOtp({required String phone});

  /// Verifies the registration OTP and signs the customer in.
  Future<Either<Failure, UserEntity>> verifyRegistration({
    required String phone,
    required String otpCode,
    required bool rememberDevice,
  });

  Future<Either<Failure, void>> requestPasswordReset({required String identifier});

  Future<Either<Failure, void>> confirmPasswordReset({
    required String identifier,
    required String newPassword,
    required String confirmPassword,
  });

  /// Restores a saved session. Returns `null` when no session exists.
  Future<Either<Failure, UserEntity?>> getCurrentUser();

  Future<Either<Failure, void>> logout();
}
