import 'dart:async';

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
import '../widgets/auth_feedback.dart';

/// SCR-27B: Lupa Password (`screen-auth-forgot-password`).
///
/// Backend `/auth/password/reset-request` accepts a phone number or email and
/// always confirms the reset via WhatsApp.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _identifierController = TextEditingController();
  String? _identifierError;
  bool _sent = false;

  @override
  void dispose() {
    _identifierController.dispose();
    super.dispose();
  }

  String _normalizedIdentifier() {
    final identifier = _identifierController.text.trim();
    return identifier.contains('@')
        ? identifier
        : InputValidators.normalizePhoneForBackend(identifier);
  }

  void _openResetConfirm() {
    unawaited(HapticFeedback.lightImpact());
    final normalized = _identifierController.text.trim().isEmpty
        ? context.read<AuthBloc>().state.resetIdentifier
        : _normalizedIdentifier();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(RouteNames.resetPasswordConfirm, extra: normalized);
    }
  }

  void _submit() {
    unawaited(HapticFeedback.lightImpact());
    final identifier = _identifierController.text.trim();
    setState(() => _identifierError = InputValidators.phoneOrEmail(identifier));
    if (_identifierError != null) return;

    context.read<AuthBloc>().add(RequestPasswordResetEvent(_normalizedIdentifier()));
  }

  void _onStateChanged(BuildContext context, AuthState state) {
    if (state.status == AuthStatus.passwordResetSent) setState(() => _sent = true);
    showAuthFeedback(context, state);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: _onStateChanged,
      builder: (context, state) => AuthScaffold(
        title: 'Lupa Password',
        subtitle: 'Atur ulang password akun Nine Anda',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _KeyBadge(),
            const SizedBox(height: AppSpacing.space3),
            const AuthCardHeading(
              title: 'Reset Password Akun',
              subtitle: 'Masukkan nomor WhatsApp atau email yang terdaftar. '
                  'Konfirmasi reset akan dikirim melalui WhatsApp.',
            ),
            const SizedBox(height: AppSpacing.space4),
            NineInput(
              controller: _identifierController,
              label: 'Nomor WhatsApp atau Email Terdaftar',
              placeholder: '0812-3456-7890 atau nama@email.com',
              keyboardType: TextInputType.emailAddress,
              leadingIcon: const Icon(TablerIcons.user_search),
              errorText: _identifierError,
              onChanged: (_) =>
                  _identifierError == null ? null : setState(() => _identifierError = null),
            ),
            if (_sent) ...[
              const SizedBox(height: AppSpacing.space4),
              const _SentNotice(),
              const SizedBox(height: AppSpacing.space3),
              NineButton.secondary(
                text: 'Sudah Verifikasi? Buat Password Baru',
                block: true,
                size: NineSize.md,
                leadingIcon: const Icon(TablerIcons.lock_check, size: 16),
                onPressed: _openResetConfirm,
              ),
            ],
            const SizedBox(height: AppSpacing.space4),
            NineButton.obsidian(
              text: 'Kirim Permintaan Reset',
              block: true,
              size: NineSize.lg,
              loading: state.isLoading,
              leadingIcon: const Icon(TablerIcons.send, size: 16, color: AppColors.primary),
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.space3),
            TextButton(
              onPressed: () => closeAuthScreen(context),
              child: Text(
                'Kembali ke Halaman Masuk',
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KeyBadge extends StatelessWidget {
  const _KeyBadge();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: AppColors.obsidian,
          borderRadius: AppRadius.squircleRadius,
        ),
        child: const Icon(TablerIcons.key, size: 24, color: AppColors.primary),
      ),
    );
  }
}

class _SentNotice extends StatelessWidget {
  const _SentNotice();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.space3),
      decoration: BoxDecoration(
        color: AppColors.successBg,
        borderRadius: AppRadius.squircleRadius,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(TablerIcons.circle_check, size: 18, color: AppColors.successText),
          const SizedBox(width: AppSpacing.space2),
          Expanded(
            child: Text(
              'Permintaan terkirim. Buka WhatsApp Anda dan ikuti instruksi untuk membuat password baru.',
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.successText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
