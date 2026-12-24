import '../../domain/entities/account_extras_entity.dart';
import '../../domain/entities/customer_account_entities.dart';

/// Demo content of the prototype. Registered only for the dev flavor.
const accountExtrasDemo = AccountExtrasEntity(
  family: FamilyCircleEntity(
    name: 'Pratama',
    members: [
      FamilyMemberEntity(
        name: 'Aditya Pratama',
        relation: 'Ayah',
        phone: '+62 812-3456-7890',
        isOwner: true,
      ),
      FamilyMemberEntity(name: 'Ratna Sari', relation: 'Ibu', phone: '+62 813-1122-3344'),
      FamilyMemberEntity(name: 'Kevin Pratama', relation: 'Anak', phone: '+62 857-4455-6677'),
      FamilyMemberEntity(name: 'Nadya Pratama', relation: 'Anak', phone: '+62 878-9988-7766'),
    ],
  ),
  warranty: WarrantyPassportEntity(
    number: '#WR-202611-99812',
    months: 24,
    unit: 'Honda HR-V (B 1999 NNE)',
    validUntil: '15 Nov 2028',
    coverage: 'Nasional Seluruh Cabang',
    history: [
      '15 Nov 2026: Pemasangan BiLED & Kalibrasi (Surabaya)',
      '10 Des 2026: Free Re-Aiming & Cek Sealant (Surabaya)',
    ],
  ),
  health: VehicleHealthEntity(
    score: 98,
    metrics: [
      HealthMetricEntity(
        label: 'Tegangan Aki & Kelistrikan',
        value: '12.8V • Normal',
        ratio: 0.95,
        isHighlighted: true,
      ),
      HealthMetricEntity(
        label: 'Temperatur Driver BiLED',
        value: '48°C • Optimal',
        ratio: 0.7,
      ),
      HealthMetricEntity(label: 'Umur Pakai LED Chip', value: '28.500 Jam', ratio: 0.9),
    ],
  ),
);

final koinHistoryDemo = <KoinTransactionEntity>[
  KoinTransactionEntity(
    id: 3,
    amount: 1250,
    description: 'Instalasi BiLED Matrix Pro',
    createdAt: DateTime(2026, 11, 4),
  ),
  KoinTransactionEntity(
    id: 2,
    amount: 1400,
    description: 'Belanja Lampu Tembak Q5 PRO',
    createdAt: DateTime(2026, 10, 19),
  ),
  KoinTransactionEntity(
    id: 1,
    amount: -200,
    description: 'Penukaran Voucher Servis',
    createdAt: DateTime(2026, 9, 10),
  ),
];
