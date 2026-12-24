import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/customer_account_entities.dart';

/// Account data that is changed or loaded on demand from the profile screens.
abstract class ICustomerAccountRepository {
  /// Lists the regions of [level] inside [parentId] (ignored for provinces).
  Future<Either<Failure, List<RegionEntity>>> getRegions(RegionLevel level, {int? parentId});
  Future<Either<Failure, void>> createAddress(AddressDraftEntity draft);
  Future<Either<Failure, void>> setPrimaryAddress(int id);
  Future<Either<Failure, void>> deleteAddress(int id);
  Future<Either<Failure, List<KoinTransactionEntity>>> getKoinHistory();
  Future<Either<Failure, void>> claimVoucher(String code);

  /// Only possible while the order is unpaid.
  Future<Either<Failure, void>> cancelOrder(String orderNumber);

  /// Only possible once the courier has delivered the parcel.
  Future<Either<Failure, void>> confirmOrderArrival(int orderId);
}
