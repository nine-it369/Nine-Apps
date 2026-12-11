import '../../../../core/errors/failure_mapper.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/accessory_hub_entity.dart';
import '../../domain/repositories/i_accessories_repository.dart';
import '../datasources/accessories_data_source.dart';

class AccessoriesRepositoryImpl implements IAccessoriesRepository {
  final IAccessoriesDataSource dataSource;

  const AccessoriesRepositoryImpl(this.dataSource);

  Future<Either<Failure, T>> _guard<T>(
    Future<T> Function() action, {
    required String fallback,
  }) async {
    try {
      return Either.right(await action());
    } on Object catch (e) {
      return Either.left(mapExceptionToFailure(e, fallback: fallback));
    }
  }

  @override
  Future<Either<Failure, AccessoryHubSummaryEntity>> getAccessoryHubSummary({
    String? vehicleId,
  }) =>
      _guard(
        () => dataSource.getAccessoryHubSummary(vehicleId: vehicleId),
        fallback: 'Gagal memuat daftar aksesoris terpasang. Silakan coba lagi.',
      );

  @override
  Future<Either<Failure, List<String>>> getPairingVehicles() => _guard(
        dataSource.getPairingVehicles,
        fallback: 'Gagal memuat daftar kendaraan untuk penautan perangkat.',
      );

  @override
  Future<Either<Failure, PairedAccessoryItemEntity>> lookupPairingDevice({
    required PairingDeviceKind kind,
    required String imei,
    required String vehicleName,
  }) =>
      _guard(
        () => dataSource.lookupPairingDevice(
          kind: kind,
          imei: imei,
          vehicleName: vehicleName,
        ),
        fallback: 'Gagal memverifikasi IMEI / Nomor Seri perangkat.',
      );
}
