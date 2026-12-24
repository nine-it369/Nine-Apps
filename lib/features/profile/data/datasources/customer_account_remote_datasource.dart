import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/network/api_client.dart';
import '../../domain/entities/customer_account_entities.dart';

abstract class ICustomerAccountRemoteDataSource {
  Future<List<RegionEntity>> getRegions(RegionLevel level, {int? parentId});
  Future<void> createAddress(AddressDraftEntity draft);
  Future<void> setPrimaryAddress(int id);
  Future<void> deleteAddress(int id);
  Future<List<KoinTransactionEntity>> getKoinHistory();
  Future<void> claimVoucher(String code);
  Future<void> cancelOrder(String orderNumber);
  Future<void> confirmOrderArrival(int orderId);
}

class CustomerAccountRemoteDataSource implements ICustomerAccountRemoteDataSource {
  final ApiClient garageClient;
  final ApiClient mallClient;

  const CustomerAccountRemoteDataSource({
    required this.garageClient,
    required this.mallClient,
  });

  @override
  Future<List<RegionEntity>> getRegions(RegionLevel level, {int? parentId}) async {
    final path = switch (level) {
      RegionLevel.province => '/address/province',
      RegionLevel.regency => '/address/regency/$parentId',
      RegionLevel.subdistrict => '/address/subdistrict/$parentId',
      RegionLevel.ward => '/address/ward/$parentId',
    };
    final rows = await _list(path);
    return [
      for (final row in rows)
        RegionEntity(id: (row['id'] as num?)?.toInt() ?? 0, name: '${row['name'] ?? ''}'),
    ];
  }

  @override
  Future<void> createAddress(AddressDraftEntity draft) => _ensureOk(
        mallClient.post<dynamic>(
          ApiEndpoints.mallAddresses,
          data: {
            'provinceId': draft.provinceId,
            'regencyId': draft.regencyId,
            'subdistrictId': draft.subdistrictId,
            'wardId': draft.wardId,
            'label': draft.label,
            'recipientName': draft.recipientName,
            'recipientPhone': draft.recipientPhone,
            'fullAddress': draft.fullAddress,
            'postalCode': draft.postalCode,
            'isPrimary': draft.isPrimary,
          },
        ),
      );

  @override
  Future<void> setPrimaryAddress(int id) =>
      _ensureOk(mallClient.put<dynamic>('${ApiEndpoints.mallAddresses}/$id/primary'));

  @override
  Future<void> deleteAddress(int id) =>
      _ensureOk(mallClient.delete<dynamic>('${ApiEndpoints.mallAddresses}/$id'));

  @override
  Future<List<KoinTransactionEntity>> getKoinHistory() async {
    final rows = await _list(ApiEndpoints.mallKoinHistory, query: {'page': 1, 'limit': 20});
    return rows.map(koinFromJson).toList();
  }

  @override
  Future<void> claimVoucher(String code) => _ensureOk(
        garageClient.post<dynamic>(ApiEndpoints.claimVoucher, data: {'code': code}),
      );

  @override
  Future<void> cancelOrder(String orderNumber) =>
      _ensureOk(mallClient.post<dynamic>(ApiEndpoints.mallCancelOrder(orderNumber)));

  @override
  Future<void> confirmOrderArrival(int orderId) =>
      _ensureOk(mallClient.post<dynamic>(ApiEndpoints.mallConfirmOrder(orderId)));

  Future<List<Map<String, dynamic>>> _list(String path, {Map<String, dynamic>? query}) async {
    final response = await mallClient.get<Map<String, dynamic>>(path, queryParameters: query);
    if (response.statusCode != 200) {
      throw ServerException(message: 'Data gagal dimuat.', statusCode: response.statusCode);
    }
    final data = response.data?['data'];
    // An empty ledger is sent as null.
    return data is List ? data.whereType<Map<String, dynamic>>().toList() : const [];
  }

  Future<void> _ensureOk(Future<dynamic> request) async {
    final status = (await request).statusCode as int? ?? 0;
    if (status < 200 || status >= 300) {
      throw ServerException(message: 'Permintaan gagal diproses.', statusCode: status);
    }
  }

  static KoinTransactionEntity koinFromJson(Map<String, dynamic> json) {
    final action = '${json['action'] ?? ''}';
    final amount = (json['amount'] as num?)?.toInt() ?? 0;
    final description = '${json['description'] ?? ''}'.trim();
    return KoinTransactionEntity(
      id: (json['id'] as num?)?.toInt() ?? 0,
      amount: action == 'spend_checkout' ? -amount.abs() : amount,
      description: description.isNotEmpty
          ? description
          : switch (action) {
              'earn_purchase' => 'Cashback belanja',
              'earn_review' => 'Bonus ulasan produk',
              'earn_affiliate' => 'Komisi afiliasi',
              'spend_checkout' => 'Dipakai saat checkout',
              'refund' => 'Pengembalian N-Coins',
              _ => 'Transaksi N-Coins',
            },
      createdAt: DateTime.tryParse('${json['createdAt'] ?? json['created_at'] ?? ''}')?.toLocal(),
    );
  }
}
