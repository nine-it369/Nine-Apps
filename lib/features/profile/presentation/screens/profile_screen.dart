import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_shadows.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/whatsapp_launcher.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../accessories/presentation/utils/accessory_formatters.dart';
import '../../../auth/presentation/blocs/auth_bloc.dart';
import '../../../auth/presentation/blocs/auth_event.dart';
import '../../../home/domain/entities/home_cockpit_entity.dart';
import '../../../home/presentation/blocs/home_bloc.dart';
import '../../../home/presentation/blocs/home_event.dart';
import '../../../home/presentation/blocs/home_state.dart';
import '../../../mall/domain/entities/mall_entities.dart';
import '../../domain/entities/account_extras_entity.dart';
import '../../domain/entities/customer_order_summary_entity.dart';
import '../blocs/profile_bloc.dart';
import '../blocs/profile_event.dart';
import '../blocs/profile_state.dart';
import '../widgets/account_sub_screen.dart';
import '../../../../shared/widgets/layout/light_status_bar.dart';
import '../../../../shared/widgets/layout/section_title.dart';
import '../../../../shared/widgets/controls/header_icon_button.dart';

part '../widgets/profile_member_card.dart';
part '../widgets/profile_tiles.dart';



IconData _vehicleIcon(HomeVehicleEntity? vehicle) =>
    vehicle?.category == HomeVehicleCategory.motorcycle
        ? TablerIcons.motorbike
        : TablerIcons.car;

/// SCR-24: Akun.
class ProfileScreen extends StatelessWidget {
  final AccountExtrasEntity extras;

  const ProfileScreen({super.key, this.extras = const AccountExtrasEntity()});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<ProfileBloc>().state;
    final vehicle = context.watch<HomeBloc>().state.activeVehicle;
    final isSignedIn = !state.user.isEmpty;
    void open(String route) => unawaited(context.push(route));

    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.dockBottomBuffer),
        child: Column(
          children: [
            _AccountHeader(
              isVerified: state.user.isVerified,
              onLogout: isSignedIn ? () => unawaited(_confirmLogout(context)) : null,
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  if (isSignedIn)
                    _MemberCard(state: state)
                  else
                    _SignInCard(isLoading: state.status == ProfileStatus.loading),
                  if (isSignedIn)
                    _Group('Akun', [
                      _Tile(
                        icon: TablerIcons.user,
                        title: 'Edit Profil',
                        subtitle: 'Perbarui identitas akun & kontak utama',
                        onTap: () => open(RouteNames.editProfile),
                      ),
                      _Tile(
                        icon: TablerIcons.lock,
                        title: 'Ganti Password',
                        subtitle: 'Perbarui kata sandi keamanan login Anda',
                        onTap: () => open(RouteNames.changePassword),
                      ),
                    ]),
                  _Group('Kendaraan', [
                    _Tile(
                      icon: _vehicleIcon(vehicle),
                      dot: vehicle == null ? null : AppColors.primary,
                      title: vehicle?.name ?? 'Kendaraan Saya',
                      subtitle: vehicle == null
                          ? 'Segera hadir'
                          : _vehicleSummary(vehicle, extras.family),
                      onTap: () => vehicle == null
                          ? showAccountMessage(context, 'Garasi digital segera hadir.')
                          : unawaited(_showVehicles(context)),
                    ),
                  ]),
                  _Group('Keluarga Saya', [
                    _Tile(
                      icon: TablerIcons.users_group,
                      dot: extras.family == null ? null : AppColors.primary,
                      title: extras.family == null
                          ? 'Lingkaran Keluarga'
                          : 'Lingkaran Keluarga ${extras.family!.name}',
                      subtitle: extras.family == null
                          ? 'Segera hadir'
                          : '${extras.family!.members.length} Anggota Terhubung',
                      onTap: () => open(RouteNames.family),
                    ),
                  ]),
                  _Group('Aktivitas', [
                    _Tile(
                      icon: TablerIcons.truck_delivery,
                      dot: _activeOrder(state.orders) == null ? null : AppColors.ink,
                      title: 'Pesanan Nine Mall',
                      subtitle: _orderSummary(state.orders),
                      onTap: () => open(RouteNames.orderHistory),
                    ),
                    _Tile(
                      icon: TablerIcons.tool,
                      title: 'Booking Bengkel',
                      subtitle: 'Riwayat reservasi & E-SPK resmi',
                      onTap: () => open(RouteNames.garageSpk),
                    ),
                    _Tile(
                      icon: TablerIcons.map_pin,
                      title: 'Daftar Alamat Pengiriman',
                      subtitle: _addressSummary(state),
                      onTap: () => open(RouteNames.savedAddresses),
                    ),
                  ]),
                  _Group('Perangkat', [
                    _Tile(
                      icon: TablerIcons.cpu,
                      dot: AppColors.primary,
                      title: 'Hub Aksesoris IoT',
                      subtitle: 'Dashcam 4K, Smart Lamp, GPS Tracker',
                      onTap: () => context.go(RouteNames.accessories),
                    ),
                    _Tile(
                      icon: TablerIcons.plus,
                      title: 'Tautkan Aksesoris Baru',
                      subtitle: 'Pindai barcode atau hubungkan perangkat IoT baru',
                      onTap: () => open(RouteNames.iotPairing),
                    ),
                  ]),
                  _Group('Bantuan', [
                    _Tile(
                      icon: TablerIcons.headset,
                      title: 'Nine Care Center 24/7',
                      subtitle: WhatsappLauncher.careNumberLabel,
                      action: _TileAction(
                        label: 'Panggil',
                        icon: TablerIcons.phone_call,
                        isDark: true,
                        onTap: () => unawaited(WhatsappLauncher.callCare(context)),
                      ),
                    ),
                    _Tile(
                      icon: TablerIcons.brand_whatsapp,
                      title: 'WhatsApp Official Care',
                      subtitle: WhatsappLauncher.careNumberLabel,
                      action: _TileAction(
                        label: 'Chat CS',
                        icon: TablerIcons.message_circle,
                        onTap: () => unawaited(
                          WhatsappLauncher.openCare(
                            context,
                            message: 'Halo Nine, saya butuh bantuan.',
                          ),
                        ),
                      ),
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _vehicleSummary(HomeVehicleEntity vehicle, FamilyCircleEntity? family) => [
        vehicle.plateNumber,
        AccessoryFormatters.kilometers(vehicle.odometerKm),
        if (family != null) '${family.members.length} Orang',
      ].join(' • ');

  static CustomerOrderSummaryEntity? _activeOrder(List<CustomerOrderSummaryEntity> orders) {
    for (final order in orders) {
      final status = MallOrderStatus.fromApi(order.status);
      if (status == MallOrderStatus.shipping || status == MallOrderStatus.awaitingPayment) {
        return order;
      }
    }
    return null;
  }

  static String _orderSummary(List<CustomerOrderSummaryEntity> orders) {
    if (orders.isEmpty) return 'Belum ada pesanan';
    final active = _activeOrder(orders);
    if (active == null) return '${orders.length} Transaksi';
    final waiting = MallOrderStatus.fromApi(active.status) == MallOrderStatus.awaitingPayment;
    return '${active.itemName ?? active.orderNumber} • '
        '${waiting ? 'Menunggu Pembayaran' : 'Dalam Pengiriman'}';
  }

  static String _addressSummary(ProfileState state) {
    final addresses = state.addresses;
    if (addresses.isEmpty) return 'Belum ada alamat';
    final cities = {for (final address in addresses) ?address.city};
    return '${addresses.length} Alamat'
        '${cities.isEmpty ? '' : ' (${cities.take(2).join(' & ')})'}';
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text('Anda perlu masuk lagi untuk belanja dan melihat riwayat.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.dangerText),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (!(confirmed ?? false) || !context.mounted) return;
    context.read<AuthBloc>().add(const LogoutEvent());
    context.read<ProfileBloc>().add(const ResetProfileEvent());
    showAccountMessage(context, 'Anda telah keluar dari akun.');
  }

  Future<void> _showVehicles(BuildContext context) {
    final home = context.read<HomeBloc>();
    return NineBottomSheet.show<void>(
      context: context,
      title: 'Kendaraan Terdaftar',
      description: 'Pilih kendaraan yang ingin dipantau',
      child: BlocBuilder<HomeBloc, HomeState>(
        bloc: home,
        builder: (sheetContext, state) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final vehicle in state.summary?.vehicles ?? const <HomeVehicleEntity>[])
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(_vehicleIcon(vehicle), color: AppColors.ink),
                title: Text(vehicle.name, style: AppTextStyles.labelLarge),
                subtitle: Text(
                  _vehicleSummary(vehicle, null),
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                ),
                trailing: vehicle.id == state.activeVehicle?.id
                    ? const Icon(TablerIcons.circle_check_filled, color: AppColors.primary)
                    : null,
                onTap: () {
                  home.add(SelectHomeVehicleEvent(vehicle.id));
                  Navigator.of(sheetContext).pop();
                },
              ),
            const SizedBox(height: 8),
            NinePillButton(
              label: 'Kesehatan & Odometer',
              leading: TablerIcons.heartbeat,
              secondary: true,
              onPressed: () {
                Navigator.of(sheetContext).pop();
                unawaited(context.push(RouteNames.vehicleHealth));
              },
            ),
          ],
        ),
      ),
    );
  }
}
