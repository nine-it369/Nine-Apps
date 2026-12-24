import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/repositories/i_customer_account_repository.dart';

enum AccountActionStatus { idle, busy, success, failure }

class AccountActionState extends Equatable {
  final AccountActionStatus status;
  final String? message;

  const AccountActionState([this.status = AccountActionStatus.idle, this.message]);

  bool get isBusy => status == AccountActionStatus.busy;

  @override
  List<Object?> get props => [status, message];
}

/// Runs one account change at a time and reports how the server answered.
class AccountActionCubit extends Cubit<AccountActionState> {
  final ICustomerAccountRepository repository;

  AccountActionCubit(this.repository) : super(const AccountActionState());

  Future<void> setPrimaryAddress(int id) =>
      _run(() => repository.setPrimaryAddress(id), 'Alamat utama diperbarui.');

  Future<void> deleteAddress(int id) =>
      _run(() => repository.deleteAddress(id), 'Alamat dihapus.');

  Future<void> claimVoucher(String code) =>
      _run(() => repository.claimVoucher(code), 'Voucher $code siap digunakan.');

  Future<void> cancelOrder(String orderNumber) =>
      _run(() => repository.cancelOrder(orderNumber), 'Pesanan $orderNumber dibatalkan.');

  Future<void> confirmOrderArrival(int orderId) => _run(
        () => repository.confirmOrderArrival(orderId),
        'Terima kasih, pesanan telah selesai.',
      );

  Future<void> _run(Future<Either<Failure, void>> Function() action, String success) async {
    if (state.isBusy) return;
    emit(const AccountActionState(AccountActionStatus.busy));
    final result = await action();
    if (isClosed) return;
    emit(result.fold(
      (failure) => AccountActionState(AccountActionStatus.failure, failure.message),
      (_) => AccountActionState(AccountActionStatus.success, success),
    ));
  }
}
