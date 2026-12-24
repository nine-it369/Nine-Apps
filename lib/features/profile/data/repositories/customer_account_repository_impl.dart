import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/customer_account_entities.dart';
import '../../domain/repositories/i_customer_account_repository.dart';
import '../datasources/customer_account_remote_datasource.dart';

class CustomerAccountRepositoryImpl implements ICustomerAccountRepository {
  final ICustomerAccountRemoteDataSource remote;

  /// Shown when the ledger cannot be loaded; injected only for the dev flavor.
  final List<KoinTransactionEntity>? demoKoinHistory;

  const CustomerAccountRepositoryImpl(this.remote, {this.demoKoinHistory});

  Future<Either<Failure, T>> _run<T>(Future<T> Function() call, String fallback) async {
    try {
      return Either.right(await call());
    } catch (e) {
      return Either.left(mapExceptionToFailure(e, fallback: fallback));
    }
  }

  @override
  Future<Either<Failure, List<RegionEntity>>> getRegions(RegionLevel level, {int? parentId}) =>
      _run(
        () => remote.getRegions(level, parentId: parentId),
        'Daftar wilayah belum dapat dimuat. Silakan coba lagi.',
      );

  @override
  Future<Either<Failure, void>> createAddress(AddressDraftEntity draft) =>
      _run(() => remote.createAddress(draft), 'Alamat belum tersimpan. Silakan coba lagi.');

  @override
  Future<Either<Failure, void>> setPrimaryAddress(int id) =>
      _run(() => remote.setPrimaryAddress(id), 'Alamat utama belum berubah. Silakan coba lagi.');

  @override
  Future<Either<Failure, void>> deleteAddress(int id) =>
      _run(() => remote.deleteAddress(id), 'Alamat belum terhapus. Silakan coba lagi.');

  @override
  Future<Either<Failure, List<KoinTransactionEntity>>> getKoinHistory() async {
    final result = await _run(
      remote.getKoinHistory,
      'Riwayat N-Coins belum dapat dimuat. Silakan coba lagi.',
    );
    final demo = demoKoinHistory;
    return result.isLeft && demo != null ? Either.right(demo) : result;
  }

  @override
  Future<Either<Failure, void>> cancelOrder(String orderNumber) => _run(
        () => remote.cancelOrder(orderNumber),
        'Pesanan belum dapat dibatalkan. Silakan coba lagi.',
      );

  @override
  Future<Either<Failure, void>> confirmOrderArrival(int orderId) => _run(
        () => remote.confirmOrderArrival(orderId),
        'Pesanan belum dapat dikonfirmasi. Silakan coba lagi.',
      );

  @override
  Future<Either<Failure, void>> claimVoucher(String code) => _run(
        () => remote.claimVoucher(code),
        'Kode tidak dapat ditukarkan. Periksa kembali kodenya.',
      );
}
