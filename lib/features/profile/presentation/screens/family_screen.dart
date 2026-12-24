import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/whatsapp_launcher.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/bento/nine_dashed_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/account_extras_entity.dart';
import '../widgets/account_sub_screen.dart';

/// SCR-FAMILY: Keluarga Saya.
class FamilyScreen extends StatelessWidget {
  final FamilyCircleEntity? family;

  const FamilyScreen({super.key, required this.family});

  void _invite(BuildContext context) =>
      showAccountMessage(context, 'Undangan anggota keluarga segera hadir.');

  void _manage(BuildContext context, FamilyMemberEntity member) {
    unawaited(
      NineBottomSheet.show<void>(
        context: context,
        title: member.name,
        description: '${member.relation} • ${member.phone}',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NinePillButton(
              label: 'Panggil ${member.name.split(' ').first}',
              leading: TablerIcons.phone_call,
              onPressed: () => unawaited(WhatsappLauncher.call(context, member.phone)),
            ),
            const SizedBox(height: 8),
            NinePillButton(
              label: 'Salin Nomor',
              leading: TablerIcons.copy,
              secondary: true,
              onPressed: () {
                unawaited(Clipboard.setData(ClipboardData(text: member.phone)));
                Navigator.of(context, rootNavigator: false).pop();
                showAccountMessage(context, 'Nomor ${member.name} disalin.');
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final circle = family;
    if (circle == null) {
      return const AccountSubScreen(
        title: 'Keluarga Saya',
        subtitle: 'Berbagi akses kendaraan',
        comingSoon: 'Berbagi kendaraan dengan anggota keluarga sedang disiapkan.',
      );
    }
    return AccountSubScreen(
      title: 'Keluarga Saya',
      subtitle: 'Lingkaran ${circle.name} • ${circle.members.length} Anggota',
      trailing: NineSquareIconButton(
        icon: TablerIcons.user_plus,
        tooltip: 'Tambah Anggota Keluarga',
        onPressed: () => _invite(context),
      ),
      children: [
        BentoCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final (index, member) in circle.members.indexed) ...[
                if (index > 0) const Divider(height: 1, color: AppColors.borderSubtle),
                _MemberRow(member: member, onManage: () => _manage(context, member)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        NineDashedCard(
          onTap: () => _invite(context),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.surfaceSubtle,
                  borderRadius: AppRadius.mdRadius,
                ),
                child: const Icon(TablerIcons.plus, size: 16, color: AppColors.ink),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tambah Anggota',
                      style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      'Bagikan tautan undangan keluarga',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MemberRow extends StatelessWidget {
  final FamilyMemberEntity member;
  final VoidCallback onManage;

  const _MemberRow({required this.member, required this.onManage});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: member.isOwner ? AppColors.ink : AppColors.surfaceSubtle,
              borderRadius: AppRadius.squircleRadius,
            ),
            child: Text(
              member.initials,
              style: AppTextStyles.labelLarge.copyWith(
                color: member.isOwner ? AppColors.primary : AppColors.ink,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  '${member.relation} • ${member.phone}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (member.isOwner)
            const NineTinyPill('Pemilik', foreground: AppColors.textSecondary)
          else ...[
            IconButton(
              tooltip: 'Chat WhatsApp ${member.name}',
              style: IconButton.styleFrom(
                backgroundColor: AppColors.successBg,
                foregroundColor: AppColors.successText,
              ),
              onPressed: () =>
                  unawaited(WhatsappLauncher.openChat(context, phone: member.phone)),
              icon: const Icon(TablerIcons.brand_whatsapp, size: 17),
            ),
            IconButton(
              tooltip: 'Kelola ${member.name}',
              onPressed: onManage,
              icon: const Icon(TablerIcons.dots_vertical, size: 16, color: AppColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}
