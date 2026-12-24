import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/user_entity.dart';
import '../entities/whatsapp_verification.dart';

abstract class IAuthRepository {
  Future<Either<Failure, UserEntity>> login({
    required String phone,
    required String password,
    required bool rememberDevice,
  });

  /// Opens a registration that is completed by messaging the WhatsApp bot. Returns the
  /// token that [verifyRegistration] needs.
  Future<Either<Failure, String>> register({
    required String name,
    required String phone,
    required String password,
    String? email,
    required AuthChannel channel,
  });

  /// Tells whether the bot has received the customer's message.
  Future<Either<Failure, WhatsappVerificationStatus>> checkVerification({
    required String phone,
    required AuthChannel channel,
  });

  /// Signs in a customer whose WhatsApp message has been received.
  Future<Either<Failure, UserEntity>> verifyRegistration({
    required String phone,
    required String verificationToken,
    required AuthChannel channel,
    required bool rememberDevice,
  });

  Future<Either<Failure, void>> requestPasswordReset({
    required String identifier,
    required AuthChannel channel,
  });

  Future<Either<Failure, void>> confirmPasswordReset({
    required String identifier,
    required String newPassword,
    required String confirmPassword,
    required AuthChannel channel,
  });

  /// Restores a saved session. Returns `null` when no session exists.
  Future<Either<Failure, UserEntity?>> getCurrentUser();

  Future<Either<Failure, void>> logout();
}
