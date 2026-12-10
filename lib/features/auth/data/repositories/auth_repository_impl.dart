import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/i_auth_repository.dart';
import '../datasources/auth_local_datasource.dart';
import '../datasources/auth_remote_datasource.dart';

class AuthRepositoryImpl implements IAuthRepository {
  final IAuthRemoteDataSource remoteDataSource;
  final IAuthLocalDataSource localDataSource;

  AuthRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
  });

  @override
  Future<Either<Failure, UserEntity>> login({
    required String phone,
    required String password,
    required bool rememberDevice,
  }) =>
      _startSession(
        () => remoteDataSource.login(phone: phone, password: password),
        rememberDevice: rememberDevice,
        fallback: 'Gagal masuk ke akun. Periksa nomor atau kata sandi Anda.',
      );

  @override
  Future<Either<Failure, void>> register({
    required String name,
    required String phone,
    required String password,
    String? email,
  }) =>
      _run(
        () async {
          await remoteDataSource.register(
            name: name,
            phone: phone,
            password: password,
            email: email,
          );
          await remoteDataSource.sendOtp(phone: phone);
        },
        fallback: 'Pendaftaran akun belum berhasil. Silakan coba lagi.',
      );

  @override
  Future<Either<Failure, void>> resendRegistrationOtp({required String phone}) => _run(
        () => remoteDataSource.sendOtp(phone: phone),
        fallback: 'Kode OTP belum terkirim. Silakan coba lagi.',
      );

  @override
  Future<Either<Failure, UserEntity>> verifyRegistration({
    required String phone,
    required String otpCode,
    required bool rememberDevice,
  }) =>
      _startSession(
        () => remoteDataSource.verifyRegistration(phone: phone, otpCode: otpCode),
        rememberDevice: rememberDevice,
        fallback: 'Kode OTP tidak valid atau sudah kedaluwarsa.',
      );

  @override
  Future<Either<Failure, void>> requestPasswordReset({required String identifier}) => _run(
        () => remoteDataSource.requestPasswordReset(identifier: identifier),
        fallback: 'Permintaan reset password belum terkirim. Silakan coba lagi.',
      );

  @override
  Future<Either<Failure, void>> confirmPasswordReset({
    required String identifier,
    required String newPassword,
    required String confirmPassword,
  }) =>
      _run(
        () => remoteDataSource.confirmPasswordReset(
          identifier: identifier,
          newPassword: newPassword,
          confirmPassword: confirmPassword,
        ),
        fallback: 'Gagal menyimpan password baru. Pastikan verifikasi WhatsApp sudah selesai.',
      );

  @override
  Future<Either<Failure, UserEntity?>> getCurrentUser() async {
    try {
      if (await localDataSource.getToken() == null) return Either.right(null);
    } catch (_) {
      // Unreadable secure storage is treated as "no saved session".
      return Either.right(null);
    }

    try {
      final user = await remoteDataSource.getCurrentUser();
      await localDataSource.saveCachedUser(user);
      return Either.right(user);
    } catch (e) {
      final failure = mapExceptionToFailure(e);
      if (failure.code == 401) {
        await localDataSource.clearSession();
        return Either.right(null);
      }
      // Offline: keep the customer's own cached profile, if any.
      final cached = await localDataSource.getCachedUser();
      return cached != null ? Either.right(cached) : Either.left(failure);
    }
  }

  @override
  Future<Either<Failure, void>> logout() => _run(
        localDataSource.clearSession,
        fallback: 'Gagal keluar dari sesi akun. Silakan coba lagi.',
      );

  /// Obtains a token, activates it, then loads the real profile. If any step
  /// fails the partial session is discarded.
  Future<Either<Failure, UserEntity>> _startSession(
    Future<String> Function() obtainToken, {
    required bool rememberDevice,
    required String fallback,
  }) async {
    try {
      final token = await obtainToken();
      await localDataSource.saveToken(token, persist: rememberDevice);
      final user = await remoteDataSource.getCurrentUser();
      await localDataSource.saveCachedUser(user);
      return Either.right(user);
    } catch (e) {
      await localDataSource.clearSession();
      return Either.left(mapExceptionToFailure(e, fallback: fallback));
    }
  }

  Future<Either<Failure, void>> _run(
    Future<void> Function() action, {
    required String fallback,
  }) async {
    try {
      await action();
      return Either.right(null);
    } catch (e) {
      return Either.left(mapExceptionToFailure(e, fallback: fallback));
    }
  }
}
