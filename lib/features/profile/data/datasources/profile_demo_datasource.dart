import '../../../auth/data/models/user_model.dart';
import '../../../garage/data/models/voucher_model.dart';
import '../models/customer_address_model.dart';
import '../models/customer_order_summary_model.dart';

/// Read-only demo data shown when the profile API is unreachable.
///
/// Registered in DI only for the `dev` flavor, so staging and production
/// always surface real failures. Mutations (update profile, change password)
/// never use demo data.
abstract class IProfileDemoDataSource {
  UserModel getProfile();
  List<VoucherModel> getCustomerVouchers();
  List<CustomerAddressModel> getAddresses();
  List<CustomerOrderSummaryModel> getOrders();
}

class ProfileDemoDataSource implements IProfileDemoDataSource {
  const ProfileDemoDataSource();

  @override
  UserModel getProfile() => const UserModel(
        id: 1,
        name: 'Aditya Pratama',
        phone: '08123456789',
        email: 'aditya.pratama@gmail.com',
        referralCode: 'AP-NINE99',
        nineKoinBalance: 2450,
        isVerified: true,
      );

  @override
  List<VoucherModel> getCustomerVouchers() => const [
        VoucherModel(
          id: 1,
          code: 'NINE-DISC-50K',
          name: 'Voucher Pemasangan Biled',
          discountMotorcycle: 50000,
          discountCar: 50000,
          minPurchase: 250000,
        ),
        VoucherModel(
          id: 2,
          code: 'NINE-ONGKIR-GRATIS',
          name: 'Gratis Ongkir Khusus Mall',
          discountMotorcycle: 20000,
          discountCar: 20000,
          minPurchase: 100000,
        ),
        VoucherModel(
          id: 3,
          code: 'NINE-CASHBACK-10K',
          name: 'Cashback Servis Kelistrikan',
          discountMotorcycle: 10000,
          discountCar: 10000,
          minPurchase: 50000,
        ),
      ];

  @override
  List<CustomerAddressModel> getAddresses() => const [
        CustomerAddressModel(
          id: 1,
          label: 'Rumah Utama',
          recipientName: 'Aditya Pratama',
          phone: '08123456789',
          fullAddress: 'Jl. Widara Raya No. 38 D-E, Grogol Petamburan',
          city: 'Jakarta Barat',
          province: 'DKI Jakarta',
          postalCode: '11460',
          isPrimary: true,
        ),
        CustomerAddressModel(
          id: 2,
          label: 'Kantor / Studio Nine',
          recipientName: 'Aditya (Workshop)',
          phone: '08123456789',
          fullAddress: 'Ruko Arcadia Daan Mogot No. 16-17, Batuceper',
          city: 'Tangerang',
          province: 'Banten',
          postalCode: '15122',
          isPrimary: false,
        ),
      ];

  @override
  List<CustomerOrderSummaryModel> getOrders() {
    final now = DateTime.now();
    return [
      CustomerOrderSummaryModel(
        id: 101,
        orderNumber: 'NINE-2026-88912',
        totalAmount: 1350000,
        status: 'shipped',
        createdAt: now.subtract(const Duration(hours: 14)),
        courier: 'J&T Express Reguler',
        trackingNumber: 'JT9928198271',
        itemsCount: 1,
        itemName: 'BiLED Matrix Pro 3.0" + Relay',
      ),
      CustomerOrderSummaryModel(
        id: 100,
        orderNumber: 'NINE-2026-77341',
        totalAmount: 450000,
        status: 'delivered',
        createdAt: now.subtract(const Duration(days: 4)),
        courier: 'SiCepat BEST',
        trackingNumber: 'SI0019283712',
        itemsCount: 1,
        itemName: 'Nine Foglamp Dual Laser',
      ),
    ];
  }
}
