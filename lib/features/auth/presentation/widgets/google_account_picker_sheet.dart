import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';

class _GoogleDemoAccount {
  final String displayName;
  final String email;

  const _GoogleDemoAccount({
    required this.displayName,
    required this.email,
  });
}

const List<_GoogleDemoAccount> _availableGoogleAccounts = [
  _GoogleDemoAccount(
    displayName: 'Aditya Pratama',
    email: 'aditya.pratama@gmail.com',
  ),
  _GoogleDemoAccount(
    displayName: 'Aditya Nine Garage',
    email: 'aditya@nine.id',
  ),
];

/// Modal Bottom Sheet Pemilih Akun Google (replicates Q4 Planning Google Account Picker).
Future<void> showGoogleAccountPickerSheet(
  BuildContext context, {
  required String mode,
}) {
  final isRegister = mode == 'register';
  final authBloc = context.read<AuthBloc>();

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetCtx) {
      return Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppRadius.sheetRadius,
        ),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.space5,
          AppSpacing.space3,
          AppSpacing.space5,
          AppSpacing.space6,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: AppRadius.pillRadius,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.space4),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.surfaceMuted,
                      borderRadius: AppRadius.mdRadius,
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: const Icon(
                      TablerIcons.brand_google,
                      size: 20,
                      color: AppColors.info,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.space3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isRegister
                              ? 'Daftar Cepat dengan Google'
                              : 'Pilih Akun Google',
                          style: AppTextStyles.h3,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Lanjutkan ke ekosistem Nine AutoSeries®',
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(sheetCtx).pop(),
                    icon: const Icon(
                      TablerIcons.x,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                    tooltip: 'Tutup',
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.space4),
              const Divider(height: 1, color: AppColors.border),
              const SizedBox(height: AppSpacing.space3),
              for (int i = 0; i < _availableGoogleAccounts.length; i++) ...[
                if (i > 0) const SizedBox(height: AppSpacing.space2),
                NineCard(
                  radius: NineCardRadius.squircle,
                  padding: NineCardPadding.sm,
                  interactive: true,
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.of(sheetCtx).pop();
                    authBloc.add(
                      LoginWithGoogleEvent(
                        email: _availableGoogleAccounts[i].email,
                        displayName: _availableGoogleAccounts[i].displayName,
                      ),
                    );
                  },
                  child: Row(
                    children: [
                      NineAvatar(
                        name: _availableGoogleAccounts[i].displayName,
                        size: NineSize.md,
                        surface: NineAvatarSurface.obsidian,
                      ),
                      const SizedBox(width: AppSpacing.space3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _availableGoogleAccounts[i].displayName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.h3.copyWith(fontSize: 13.5),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              _availableGoogleAccounts[i].email,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        TablerIcons.chevron_right,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.space3),
              Text(
                'Dengan melanjutkan, Anda menyetujui Syarat & Ketentuan serta Kebijakan Privasi Nine®.',
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
