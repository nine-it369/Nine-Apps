import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/errors/failures.dart';
import 'package:nine_apps/core/usecase/usecase.dart';
import 'package:nine_apps/features/profile/domain/repositories/i_customer_account_repository.dart';
import 'package:nine_apps/features/profile/presentation/blocs/account_action_cubit.dart';

/// Records the order actions a screen asks for.
class FakeAccountRepository extends Fake implements ICustomerAccountRepository {
  final cancelled = <String>[];
  final confirmed = <int>[];

  @override
  Future<Either<Failure, void>> cancelOrder(String orderNumber) async {
    cancelled.add(orderNumber);
    return Either.right(null);
  }

  @override
  Future<Either<Failure, void>> confirmOrderArrival(int orderId) async {
    confirmed.add(orderId);
    return Either.right(null);
  }
}

Widget withAccountActions(Widget child, [FakeAccountRepository? repository]) =>
    BlocProvider<AccountActionCubit>(
      create: (_) => AccountActionCubit(repository ?? FakeAccountRepository()),
      child: child,
    );
