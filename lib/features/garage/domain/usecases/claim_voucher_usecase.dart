import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/voucher_entity.dart';
import '../repositories/i_garage_repository.dart';

/// Adds a private voucher to the signed-in customer's account.
class ClaimVoucherUseCase implements UseCase<VoucherEntity, String> {
  final IGarageRepository repository;
  ClaimVoucherUseCase(this.repository);

  @override
  Future<Either<Failure, VoucherEntity>> call(String code) => repository.claimVoucher(code);
}
