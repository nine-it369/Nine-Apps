import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/customer_account_entities.dart';
import '../../domain/repositories/i_customer_account_repository.dart';

class KoinHistoryState extends Equatable {
  /// Null while loading and after a failure.
  final List<KoinTransactionEntity>? transactions;
  final String? errorMessage;

  const KoinHistoryState({this.transactions, this.errorMessage});

  @override
  List<Object?> get props => [transactions, errorMessage];
}

class KoinHistoryCubit extends Cubit<KoinHistoryState> {
  final ICustomerAccountRepository repository;

  KoinHistoryCubit(this.repository) : super(const KoinHistoryState());

  Future<void> load() async {
    emit(const KoinHistoryState());
    final result = await repository.getKoinHistory();
    if (isClosed) return;
    emit(result.fold(
      (failure) => KoinHistoryState(errorMessage: failure.message),
      (rows) => KoinHistoryState(transactions: rows),
    ));
  }
}
