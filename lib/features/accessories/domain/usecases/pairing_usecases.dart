import 'package:equatable/equatable.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/accessory_hub_entity.dart';
import '../repositories/i_accessories_repository.dart';

class GetPairingVehiclesUseCase implements UseCase<List<String>, NoParams> {
  final IAccessoriesRepository repository;

  const GetPairingVehiclesUseCase(this.repository);

  @override
  Future<Either<Failure, List<String>>> call(NoParams params) =>
      repository.getPairingVehicles();
}

class LookupPairingDeviceParams extends Equatable {
  final PairingDeviceKind kind;
  final String imei;
  final String vehicleName;

  const LookupPairingDeviceParams({
    required this.kind,
    required this.imei,
    required this.vehicleName,
  });

  @override
  List<Object?> get props => [kind, imei, vehicleName];
}

class LookupPairingDeviceUseCase
    implements UseCase<PairedAccessoryItemEntity, LookupPairingDeviceParams> {
  final IAccessoriesRepository repository;

  const LookupPairingDeviceUseCase(this.repository);

  @override
  Future<Either<Failure, PairedAccessoryItemEntity>> call(
    LookupPairingDeviceParams params,
  ) =>
      repository.lookupPairingDevice(
        kind: params.kind,
        imei: params.imei,
        vehicleName: params.vehicleName,
      );
}
