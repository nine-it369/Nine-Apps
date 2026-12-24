import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../garage/domain/entities/voucher_entity.dart';
import '../../domain/entities/customer_address_entity.dart';
import '../../domain/entities/customer_order_summary_entity.dart';
import '../../domain/repositories/i_profile_repository.dart';
import '../datasources/profile_demo_datasource.dart';
import '../datasources/profile_remote_datasource.dart';

class ProfileRepositoryImpl implements IProfileRepository {
  final IProfileRemoteDataSource remoteDataSource;

  /// Optional read-only fallback, injected only for the `dev` flavor.
  final IProfileDemoDataSource? demoDataSource;

  const ProfileRepositoryImpl(this.remoteDataSource, {this.demoDataSource});

  /// Reads from the API; on failure returns demo data when available,
  /// otherwise a sanitized [Failure].
  Future<Either<Failure, T>> _read<T>(
    Future<T> Function() remote,
    T Function(IProfileDemoDataSource demo) demo, {
    required String fallbackMessage,
  }) async {
    try {
      return Either.right(await remote());
    } catch (e) {
      final failure = mapExceptionToFailure(e, fallback: fallbackMessage);
      final demoSource = demoDataSource;
      // A guest must not be shown the demo customer as if it were them.
      if (demoSource != null && failure.code != 401) return Either.right(demo(demoSource));
      return Either.left(failure);
    }
  }

  @override
  Future<Either<Failure, UserEntity>> getProfile() => _read<UserEntity>(
        remoteDataSource.getProfile,
        (demo) => demo.getProfile(),
        fallbackMessage: 'Gagal memuat profil akun. Silakan coba lagi.',
      );

  @override
  Future<Either<Failure, List<VoucherEntity>>> getCustomerVouchers() =>
      _read<List<VoucherEntity>>(
        remoteDataSource.getCustomerVouchers,
        (demo) => demo.getCustomerVouchers(),
        fallbackMessage: 'Gagal memuat daftar voucher. Silakan coba lagi.',
      );

  @override
  Future<Either<Failure, List<CustomerAddressEntity>>> getAddresses() =>
      _read<List<CustomerAddressEntity>>(
        remoteDataSource.getAddresses,
        (demo) => demo.getAddresses(),
        fallbackMessage: 'Gagal memuat alamat tersimpan. Silakan coba lagi.',
      );

  @override
  Future<Either<Failure, List<CustomerOrderSummaryEntity>>> getOrders() =>
      _read<List<CustomerOrderSummaryEntity>>(
        remoteDataSource.getOrders,
        (demo) => demo.getOrders(),
        fallbackMessage: 'Gagal memuat riwayat pesanan. Silakan coba lagi.',
      );

  @override
  Future<Either<Failure, UserEntity>> updateProfile({
    required String name,
    String? email,
  }) async {
    try {
      final user = await remoteDataSource.updateProfile(name: name, email: email);
      return Either.right(user);
    } catch (e) {
      return Either.left(
        mapExceptionToFailure(e, fallback: 'Perubahan profil belum tersimpan. Silakan coba lagi.'),
      );
    }
  }

  @override
  Future<Either<Failure, void>> changePassword({
    required String newPassword,
  }) async {
    try {
      await remoteDataSource.changePassword(
        newPassword: newPassword,
      );
      return Either.right(null);
    } catch (e) {
      return Either.left(
        mapExceptionToFailure(e, fallback: 'Kata sandi belum berhasil diubah. Silakan coba lagi.'),
      );
    }
  }
}
