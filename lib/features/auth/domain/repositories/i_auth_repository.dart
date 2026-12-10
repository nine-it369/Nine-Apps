import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/user_entity.dart';

abstract class IAuthRepository {
  Future<Either<Failure, UserEntity>> login({
    required String phone,
    required String password,
    bool rememberDevice = true,
  });

  Future<Either<Failure, UserEntity>> register({
    required String name,
    required String phone,
    required String password,
    String? email,
  });

  Future<Either<Failure, String>> requestWhatsAppOtp({
    required String phone,
  });

  Future<Either<Failure, UserEntity>> verifyWhatsAppOtp({
    required String phone,
    required String otpCode,
    bool rememberDevice = true,
  });

  Future<Either<Failure, UserEntity>> loginWithGoogle({
    required String email,
    required String displayName,
  });

  Future<Either<Failure, String>> requestPasswordReset({
    required String identifier,
    required String channel,
  });

  Future<Either<Failure, UserEntity?>> getCurrentUser();

  Future<Either<Failure, void>> logout();
}
