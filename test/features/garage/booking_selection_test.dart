import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/core/utils/date_time_utils.dart';
import 'package:nine_apps/features/garage/data/models/package_model.dart';
import 'package:nine_apps/features/garage/domain/entities/booking_variant_item_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/package_entity.dart';
import 'package:nine_apps/features/garage/domain/entities/variant_entity.dart';
import 'package:nine_apps/features/garage/presentation/blocs/booking_state.dart';

/// Shape taken from `GET /packages` of the garage backend.
const _packageJson = {
  'id': 7,
  'name': 'Paket Retrofit',
  'price': 3100000,
  'now_price': 2450000,
  'is_active': true,
  'variants': [
    {
      'variant_id': 50,
      'qty': 2,
      'variant': {
        'id': 50,
        'name': 'Devil Eye',
        'is_active': true,
        'children': [
          {'id': 51, 'name': 'Devil Eye Red', 'is_active': true},
          {'id': 52, 'name': 'Devil Eye Ice Blue', 'is_active': true},
        ],
      },
    },
    {
      'variant_id': 60,
      'qty': 1,
      'variant': {'id': 60, 'name': 'Relay', 'is_active': true},
    },
  ],
};

VariantRequiredServiceEntity _service(int id, String type, {bool ev = false}) =>
    VariantRequiredServiceEntity(
      serviceId: id,
      serviceName: 'Pasang $type',
      servicePrice: 100000,
      serviceDiscPrice: 80000,
      estimatedMinutes: 60,
      requiredTechnicians: 1,
      vehicleType: type,
      isEv: ev,
      isMandatory: false,
    );

void main() {
  test('a package only asks for parts that have options', () {
    final PackageEntity package = PackageModel.fromJson(_packageJson);
    expect(package.variantSlots.map((s) => s.variantId), [50, 60]);
    expect(package.choiceSlots.map((s) => s.variantId), [50]);
    expect(package.choiceSlots.single.qty, 2);
  });

  test('step 3 stays blocked until every package option is chosen', () {
    final package = PackageModel.fromJson(_packageJson);
    final open = BookingState(selectedPackages: [package]);
    expect(open.fieldErrors(3)['items'], contains('Paket Retrofit'));

    final chosen = open.copyWith(
      selectedPackageChildren: {
        7: {50: 52},
      },
      selectedVariants: const [
        BookingVariantItemEntity(variantId: 52, packageId: 7, qty: 2),
      ],
    );
    expect(chosen.isStep3Valid, isTrue);
    expect(chosen.selectedItemCount, 1, reason: 'package parts are not separate items');
  });

  test('installation uses the service of the chosen vehicle', () {
    final variant = VariantEntity(
      id: 1,
      name: 'BiLED',
      price: 1000,
      nowPrice: 1000,
      requiredServices: [
        _service(11, 'motorcycle'),
        _service(12, 'car'),
        _service(13, 'car', ev: true),
      ],
    );
    expect(variant.installServiceFor(vehicleType: 'car', isEv: false)?.serviceId, 12);
    expect(variant.installServiceFor(vehicleType: 'car', isEv: true)?.serviceId, 13);
    expect(variant.installServiceFor(vehicleType: 'motorcycle', isEv: true)?.serviceId, 11);
  });

  test('contact step needs one valid channel and the complaint', () {
    const base = BookingState(
      customerName: 'Budi',
      cityId: 1,
      custAddress: 'Jl. Merdeka 1',
      notes: 'Lampu redup',
    );
    expect(base.fieldErrors(1).keys, ['phone']);
    expect(base.copyWith(customerEmail: 'budi@nine.id').isStep1Valid, isTrue);
    expect(base.copyWith(customerPhone: '81234567890').isStep1Valid, isTrue);
    expect(base.copyWith(customerPhone: '12345').fieldErrors(1).keys, ['phone']);
    expect(
      base.copyWith(customerEmail: 'budi@nine.id', notes: '').fieldErrors(1).keys,
      ['notes'],
    );
  });

  test('dates are written in Indonesian without locale setup', () {
    expect(DateTimeUtils.apiDateLabel('2026-11-04'), 'Rabu, 04 Nov 2026');
    expect(DateTimeUtils.apiDateLabel('-'), '-');
    expect(DateTimeUtils.dayAbbreviation(DateTime(2026, 11, 4)), 'RAB');
  });
}
