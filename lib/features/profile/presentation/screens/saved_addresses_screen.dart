import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../mall/presentation/widgets/mall_shared_widgets.dart';
import '../../domain/entities/customer_address_entity.dart';
import '../blocs/account_action_cubit.dart';
import '../blocs/profile_bloc.dart';
import '../blocs/profile_event.dart';
import '../blocs/profile_state.dart';
import '../widgets/account_sub_screen.dart';

/// SCR-26D: Daftar Alamat.
class SavedAddressesScreen extends StatelessWidget {
  const SavedAddressesScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final bloc = context.read<ProfileBloc>();
    final saved = await context.push<bool>(RouteNames.addAddress);
    if (saved != true) return;
    bloc.add(const LoadProfileEvent());
    if (context.mounted) showAccountMessage(context, 'Alamat baru tersimpan.');
  }

  Future<void> _confirmDelete(BuildContext context, CustomerAddressEntity address) async {
    final cubit = context.read<AccountActionCubit>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Alamat?'),
        content: Text('Alamat "${address.label}" akan dihapus dari akun Anda.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.dangerText),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (confirmed ?? false) await cubit.deleteAddress(address.id);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AccountActionCubit, AccountActionState>(
      listener: (context, state) {
        final message = state.message;
        if (message != null) showAccountMessage(context, message);
        if (state.status == AccountActionStatus.success) {
          context.read<ProfileBloc>().add(const LoadProfileEvent());
        }
      },
      child: BlocBuilder<ProfileBloc, ProfileState>(
        builder: (context, state) {
          final isBusy =
              context.select((AccountActionCubit cubit) => cubit.state.isBusy);
          return AccountSubScreen(
            title: 'Daftar Alamat',
            subtitle: 'Kelola alamat pengiriman belanja Nine Mall',
            children: [
              if (state.addresses.isEmpty) ...[
                const MallMessageCard(
                  icon: TablerIcons.map_pin,
                  title: 'Belum Ada Alamat',
                  message: 'Tambahkan alamat agar pesanan Nine Mall bisa dikirim.',
                ),
                const SizedBox(height: 12),
              ],
              for (final address in state.addresses) ...[
                _AddressCard(
                  address: address,
                  onSetPrimary: isBusy
                      ? null
                      : () => unawaited(
                            context
                                .read<AccountActionCubit>()
                                .setPrimaryAddress(address.id),
                          ),
                  onDelete:
                      isBusy ? null : () => unawaited(_confirmDelete(context, address)),
                ),
                const SizedBox(height: 12),
              ],
              NinePillButton(
                label: 'Tambah Alamat Baru',
                leading: TablerIcons.plus,
                onPressed: () => unawaited(_add(context)),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  final CustomerAddressEntity address;
  final VoidCallback? onSetPrimary;
  final VoidCallback? onDelete;

  const _AddressCard({
    required this.address,
    required this.onSetPrimary,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final city = address.city;
    final region = [
      address.fullAddress,
      city,
      [address.province, address.postalCode].nonNulls.join(' '),
    ].nonNulls.where((part) => part.trim().isNotEmpty).join(', ');
    return BentoCard(
      borderColor: address.isPrimary ? AppColors.ink : null,
      borderWidth: address.isPrimary ? 2 : 1,
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  city == null || city.isEmpty ? address.label : '${address.label} ($city)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              if (address.isPrimary)
                const NineTinyPill(
                  'Utama',
                  background: AppColors.ink,
                  foreground: AppColors.textInverse,
                )
              else
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.ink),
                  onPressed: onSetPrimary,
                  child: Text('Jadikan Utama', style: AppTextStyles.tabularSmall),
                ),
              IconButton(
                tooltip: 'Hapus alamat ${address.label}',
                onPressed: onDelete,
                icon: const Icon(TablerIcons.trash, size: 16, color: AppColors.textMuted),
              ),
            ],
          ),
          Text(
            '${address.recipientName} • ${address.phone}',
            style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(
              region,
              style: AppTextStyles.bodySmall
                  .copyWith(color: AppColors.textSecondary, height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
}
