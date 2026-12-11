import 'package:equatable/equatable.dart';
import '../../../auth/domain/entities/user_entity.dart';
import '../../../garage/domain/entities/voucher_entity.dart';
import '../../domain/entities/customer_address_entity.dart';
import '../../domain/entities/customer_order_summary_entity.dart';

enum ProfileStatus { initial, loading, loaded, success, error }

class ProfileState extends Equatable {
  final ProfileStatus status;
  final UserEntity user;
  final List<VoucherEntity> vouchers;
  final List<CustomerAddressEntity> addresses;
  final List<CustomerOrderSummaryEntity> orders;
  final String? errorMessage;
  final String? successMessage;

  /// Set when the order history could not be loaded (never shown as "empty").
  final String? ordersErrorMessage;

  const ProfileState({
    this.status = ProfileStatus.initial,
    this.user = UserEntity.empty,
    this.vouchers = const [],
    this.addresses = const [],
    this.orders = const [],
    this.errorMessage,
    this.successMessage,
    this.ordersErrorMessage,
  });

  ProfileState copyWith({
    ProfileStatus? status,
    UserEntity? user,
    List<VoucherEntity>? vouchers,
    List<CustomerAddressEntity>? addresses,
    List<CustomerOrderSummaryEntity>? orders,
    String? errorMessage,
    String? successMessage,
    String? ordersErrorMessage,
    bool clearOrdersError = false,
  }) {
    return ProfileState(
      status: status ?? this.status,
      user: user ?? this.user,
      vouchers: vouchers ?? this.vouchers,
      addresses: addresses ?? this.addresses,
      orders: orders ?? this.orders,
      errorMessage: errorMessage,
      successMessage: successMessage,
      ordersErrorMessage: clearOrdersError ? null : (ordersErrorMessage ?? this.ordersErrorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        user,
        vouchers,
        addresses,
        orders,
        errorMessage,
        successMessage,
        ordersErrorMessage,
      ];
}
