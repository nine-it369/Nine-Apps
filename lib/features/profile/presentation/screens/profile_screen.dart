import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../shared/widgets/layout/tab_page_status_bar.dart';
import '../../../../shared/widgets/controls/art_dropdown.dart';
import '../../../../shared/widgets/media/nine_art.dart';
import '../../../../core/router/route_names.dart';
import '../../../auth/presentation/widgets/auth_feedback.dart';
import '../../../auth/domain/entities/whatsapp_verification.dart';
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
      body: TabPageStatusBar(
        headerExtent: 60,
        child: SingleChildScrollView(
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
                        art: NineArt.profile,
                        title: 'Edit Profil',
                        subtitle: 'Perbarui identitas akun & kontak utama',
                        onTap: () => open(RouteNames.editProfile),
                      ),
                      _Tile(
                        art: NineArt.password,
                        title: 'Ganti Password',
                        subtitle: 'Perbarui kata sandi keamanan login Anda',
                        onTap: () => open(RouteNames.changePassword),
                      ),
                    ]),
                  _Group('Kendaraan', [
                    if (vehicle == null)
                      _Tile(
                        art: NineArt.car,
                        title: 'Kendaraan Saya',
                        subtitle: 'Segera hadir',
                        onTap: () => showAccountMessage(context, 'Garasi digital segera hadir.'),
                      )
                    else
                      ArtDropdown(
                        items: _vehicleItems(context, vehicle),
                        builder: (_, isOpen, toggle) => _Tile(
                          art: _vehicleArt(vehicle),
                          title: vehicle.name,
                          subtitle: _vehicleSummary(vehicle, extras.family),
                          isOpen: isOpen,
                          onTap: toggle,
                        ),
                      ),
                  ]),
                  _Group('Keluarga Saya', [
                    _Tile(
                      art: NineArt.family,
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
                      art: NineArt.order,
                      title: 'Pesanan Nine Mall',
                      subtitle: _orderSummary(state.orders),
                      onTap: () => open(RouteNames.orderHistory),
                    ),
                    _Tile(
                      art: NineArt.booking,
                      title: 'Booking Bengkel',
                      subtitle: 'Riwayat reservasi & E-SPK resmi',
                      onTap: () => open(RouteNames.garageSpk),
                    ),
                    _Tile(
                      art: NineArt.address,
                      title: 'Daftar Alamat Pengiriman',
                      subtitle: _addressSummary(state),
                      onTap: () => open(RouteNames.savedAddresses),
                    ),
                  ]),
                  _Group('Perangkat', [
                    _Tile(
                      art: NineArt.devices,
                      title: 'Hub Aksesoris IoT',
                      subtitle: 'Dashcam 4K, Smart Lamp, GPS Tracker',
                      onTap: () => context.go(RouteNames.accessories),
                    ),
                    _Tile(
                      art: NineArt.link,
                      title: 'Tautkan Aksesoris Baru',
                      subtitle: 'Pindai barcode atau hubungkan perangkat IoT baru',
                      onTap: () => open(RouteNames.iotPairing),
                    ),
                  ]),
                  _Group('Bantuan', [
                    _Tile(
                      art: NineArt.care,
                      title: 'Nine Care Center 24/7',
                      subtitle: WhatsappLauncher.careNumberLabel,
                      action: _TileAction(
                        label: 'Panggil',
                        icon: TablerIcons.phone_call,
                        isPrimary: true,
                        onTap: () => unawaited(WhatsappLauncher.callCare(context)),
                      ),
                    ),
                    _Tile(
                      art: NineArt.whatsapp,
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
    final confirmed = await confirmAccountAction(
      context,
      title: 'Keluar dari Akun?',
      message: 'Anda perlu masuk lagi untuk belanja dan melihat riwayat.',
      confirmLabel: 'Keluar',
    );
    if (!confirmed || !context.mounted) return;
    context.read<AuthBloc>().add(const LogoutEvent());
    context.read<ProfileBloc>().add(const ResetProfileEvent());
    showAccountMessage(context, 'Anda telah keluar dari akun.');
  }

  static NineArt _vehicleArt(HomeVehicleEntity vehicle) =>
      vehicle.category == HomeVehicleCategory.motorcycle ? NineArt.motor : NineArt.car;

  static List<ArtDropdownItem> _vehicleItems(BuildContext context, HomeVehicleEntity active) {
    final home = context.read<HomeBloc>();
    return [
      for (final vehicle in home.state.summary?.vehicles ?? const <HomeVehicleEntity>[])
        ArtDropdownItem(
          art: _vehicleArt(vehicle),
          title: vehicle.name,
          subtitle: _vehicleSummary(vehicle, null),
          selected: vehicle.id == active.id,
          onTap: () => home.add(SelectHomeVehicleEvent(vehicle.id)),
        ),
      ArtDropdownItem(
        art: NineArt.health,
        title: 'Kesehatan & Odometer',
        subtitle: 'Kondisi komponen & jarak tempuh',
        onTap: () => unawaited(context.push(RouteNames.vehicleHealth)),
      ),
    ];
  }
}
