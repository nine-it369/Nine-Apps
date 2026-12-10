import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/input_validators.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';

enum _ResetChannel { email, whatsapp }

/// SCR-27B: Lupa Password Screen (`screen-auth-forgot-password`)
/// Replicates D:\Q4 Planning\design\src\modules\settings\settings.template.html
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _identifierController = TextEditingController();
  _ResetChannel _selectedChannel = _ResetChannel.email;
  String? _identifierError;

  @override
  void dispose() {
    _identifierController.dispose();
    super.dispose();
  }

  void _goBackToLogin() {
    HapticFeedback.lightImpact();
    context.read<AuthBloc>().add(const ClearAuthFeedbackEvent());
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go(RouteNames.login);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _submitResetRequest() {
    HapticFeedback.lightImpact();
    final identifier = _identifierController.text.trim();
    final err = _selectedChannel == _ResetChannel.email
        ? InputValidators.email(identifier, required: true)
        : InputValidators.phone(identifier);

    setState(() => _identifierError = err);
    if (err != null) return;

    final normalized = _selectedChannel == _ResetChannel.whatsapp
        ? InputValidators.normalizePhoneForBackend(identifier)
        : identifier;

    context.read<AuthBloc>().add(
          RequestPasswordResetEvent(
            identifier: normalized,
            channel: _selectedChannel.name,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state.status == AuthStatus.passwordResetSent &&
            state.infoMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.successText,
              content: Text(state.infoMessage!),
            ),
          );
        } else if (state.status == AuthStatus.error &&
            state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.dangerText,
              content: Text(state.errorMessage!),
            ),
          );
        }
      },
      builder: (context, state) {
        final isLoading = state.status == AuthStatus.loading;
        final isSent = state.status == AuthStatus.passwordResetSent;

        return Scaffold(
          backgroundColor: AppColors.canvas,
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenGutter,
                AppSpacing.space2,
                AppSpacing.screenGutter,
                AppSpacing.space8,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NinePageHeader(
                    title: 'Lupa Password',
                    subtitle: 'Atur ulang password akun Nine Anda',
                    onBackPressed: _goBackToLogin,
                  ),
                  const SizedBox(height: AppSpacing.space4),
                  NineCard(
                    radius: NineCardRadius.bento,
                    padding: NineCardPadding.lg,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Center(
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: AppColors.obsidian,
                              borderRadius: AppRadius.squircleRadius,
                            ),
                            child: const Icon(
                              TablerIcons.key,
                              size: 24,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.space3),
                        Text(
                          'Reset Password Akun',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.h3,
                        ),
                        const SizedBox(height: AppSpacing.space1),
                        Text(
                          'Masukkan email atau nomor WhatsApp yang terdaftar. Kami akan mengirimkan instruksi dan tautan verifikasi pembuatan password baru.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.space4),
                        NineInput(
                          controller: _identifierController,
                          label: _selectedChannel == _ResetChannel.email
                              ? 'Email Terdaftar'
                              : 'Nomor WhatsApp Terdaftar',
                          placeholder: _selectedChannel == _ResetChannel.email
                              ? 'nama@email.com'
                              : '0812-3456-7890',
                          keyboardType: _selectedChannel == _ResetChannel.email
                              ? TextInputType.emailAddress
                              : TextInputType.phone,
                          leadingIcon: Icon(
                            _selectedChannel == _ResetChannel.email
                                ? TablerIcons.mail
                                : TablerIcons.brand_whatsapp,
                          ),
                          errorText: _identifierError,
                          onChanged: (_) {
                            if (_identifierError != null) {
                              setState(() => _identifierError = null);
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.space4),
                        Text(
                          'Kirim Tautan / Kode Verifikasi Ke:',
                          style: AppTextStyles.labelMedium.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.space2),
                        NineRadioSelectionTile(
                          title: 'Email Resmi Akun',
                          subtitle: 'Kirim tautan reset ke inbox email terdaftar',
                          leading: const Icon(TablerIcons.mail),
                          selected: _selectedChannel == _ResetChannel.email,
                          onTap: () {
                            HapticFeedback.lightImpact();
                            setState(() {
                              _selectedChannel = _ResetChannel.email;
                              _identifierError = null;
                            });
                          },
                        ),
                        const SizedBox(height: AppSpacing.space2),
                        NineRadioSelectionTile(
                          title: 'WhatsApp Official OTP',
                          subtitle: 'Kirim kode verifikasi instan via WhatsApp',
                          leading: const Icon(TablerIcons.brand_whatsapp),
                          selected: _selectedChannel == _ResetChannel.whatsapp,
                          onTap: () {
                            HapticFeedback.lightImpact();
                            setState(() {
                              _selectedChannel = _ResetChannel.whatsapp;
                              _identifierError = null;
                            });
                          },
                        ),
                        if (isSent && state.infoMessage != null) ...[
                          const SizedBox(height: AppSpacing.space4),
                          Container(
                            padding: const EdgeInsets.all(AppSpacing.space3),
                            decoration: BoxDecoration(
                              color: AppColors.successBg,
                              borderRadius: AppRadius.squircleRadius,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  TablerIcons.circle_check,
                                  size: 18,
                                  color: AppColors.successText,
                                ),
                                const SizedBox(width: AppSpacing.space2),
                                Expanded(
                                  child: Text(
                                    state.infoMessage!,
                                    style: AppTextStyles.bodySmall.copyWith(
                                      color: AppColors.successText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: AppSpacing.space4),
                        NineButton.obsidian(
                          text: 'Kirim Tautan Reset Password',
                          block: true,
                          size: NineSize.lg,
                          loading: isLoading,
                          leadingIcon: const Icon(
                            TablerIcons.send,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          onPressed: _submitResetRequest,
                        ),
                        const SizedBox(height: AppSpacing.space4),
                        const Divider(height: 1, color: AppColors.border),
                        const SizedBox(height: AppSpacing.space3),
                        TextButton(
                          onPressed: _goBackToLogin,
                          child: Text(
                            'Kembali ke Halaman Masuk',
                            style: AppTextStyles.labelMedium.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                  'Menghubungkan ke Nine Care Center 24/7...',
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            TablerIcons.headset,
                            size: 15,
                            color: AppColors.textSecondary,
                          ),
                          label: Text(
                            'Butuh bantuan CS Nine 24/7?',
                            style: AppTextStyles.bodySmall.copyWith(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
