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

/// SCR-27B-CONFIRM: Buat Password Baru (`POST /auth/password/reset-confirm`).
///
/// Shown after the customer requests a password reset and confirms via WhatsApp.
class ResetPasswordConfirmScreen extends StatefulWidget {
  final String? initialIdentifier;

  const ResetPasswordConfirmScreen({
    super.key,
    this.initialIdentifier,
  });

  @override
  State<ResetPasswordConfirmScreen> createState() =>
      _ResetPasswordConfirmScreenState();
}

class _ResetPasswordConfirmScreenState extends State<ResetPasswordConfirmScreen> {
  late final TextEditingController _identifierController;
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _identifierError;
  String? _newPasswordError;
  String? _confirmPasswordError;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialIdentifier ??
        context.read<AuthBloc>().state.resetIdentifier ??
        '';
    _identifierController = TextEditingController(text: initial);
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    unawaited(HapticFeedback.lightImpact());
    final rawIdentifier = _identifierController.text.trim();
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    final idErr = InputValidators.phoneOrEmail(rawIdentifier);
    final passErr = InputValidators.password(newPassword);
    String? confirmErr;
    if (confirmPassword.isEmpty) {
      confirmErr = 'Konfirmasi password wajib diisi';
    } else if (confirmPassword != newPassword) {
      confirmErr = 'Konfirmasi password tidak cocok';
    }

    setState(() {
      _identifierError = idErr;
      _newPasswordError = passErr;
      _confirmPasswordError = confirmErr;
    });

    if (idErr != null || passErr != null || confirmErr != null) return;

    final normalized = rawIdentifier.contains('@')
        ? rawIdentifier
        : InputValidators.normalizePhoneForBackend(rawIdentifier);

    context.read<AuthBloc>().add(
          ConfirmPasswordResetEvent(
            identifier: normalized,
            newPassword: newPassword,
            confirmPassword: confirmPassword,
          ),
        );
  }

  void _onStateChanged(BuildContext context, AuthState state) {
    if (state.status == AuthStatus.passwordResetCompleted) {
      showAuthSnackBar(
        context,
        state.infoMessage ?? 'Password baru berhasil disimpan. Silakan masuk kembali.',
        success: true,
      );
      context.read<AuthBloc>().add(const ClearAuthFeedbackEvent());
      final router = GoRouter.maybeOf(context);
      if (router != null) {
        router.go(RouteNames.login);
      } else {
        unawaited(Navigator.of(context).maybePop());
      }
    } else {
      showAuthFeedback(context, state);
    }
  }

  void _clearError(VoidCallback reset, String? current) {
    if (current != null) setState(reset);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: _onStateChanged,
      builder: (context, state) => AuthScaffold(
        title: 'Buat Password Baru',
        subtitle: 'Selesaikan pengaturan ulang kata sandi',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _LockBadge(),
            const SizedBox(height: AppSpacing.space3),
            const AuthCardHeading(
              title: 'Password Baru Akun Nine',
              subtitle:
                  'Pastikan Anda sudah menyetujui konfirmasi reset melalui WhatsApp sebelum menyimpan password baru.',
            ),
            const SizedBox(height: AppSpacing.space4),
            AuthField(
              controller: _identifierController,
              label: 'Nomor WhatsApp atau Email Terdaftar',
              hint: '0812-3456-7890 atau nama@email.com',
              icon: TablerIcons.user_check,
              error: _identifierError,
              autofillHints: const [AutofillHints.username],
              onChanged: (_) => _clearError(() => _identifierError = null, _identifierError),
            ),
            const SizedBox(height: AppSpacing.space3),
            AuthField(
              controller: _newPasswordController,
              label: 'Password Baru',
              hint: 'Minimal 8 karakter',
              isPassword: true,
              error: _newPasswordError,
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) => _clearError(() => _newPasswordError = null, _newPasswordError),
            ),
            const SizedBox(height: AppSpacing.space2),
            AuthPasswordStrength(_newPasswordController),
            const SizedBox(height: AppSpacing.space3),
            AuthField(
              controller: _confirmPasswordController,
              label: 'Konfirmasi Password Baru',
              hint: 'Ulangi password baru Anda',
              isPassword: true,
              error: _confirmPasswordError,
              autofillHints: const [AutofillHints.newPassword],
              onChanged: (_) =>
                  _clearError(() => _confirmPasswordError = null, _confirmPasswordError),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.space4),
            NineButton.obsidian(
              text: 'Simpan Password Baru',
              block: true,
              size: NineSize.lg,
              loading: state.isLoading,
              leadingIcon: const Icon(
                TablerIcons.check,
                size: 16,
                color: AppColors.primary,
              ),
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.space3),
            TextButton(
              onPressed: () => closeAuthScreen(context),
              child: Text(
                'Kembali',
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

class _LockBadge extends StatelessWidget {
  const _LockBadge();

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
        child: const Icon(
          TablerIcons.lock_check,
          size: 24,
          color: AppColors.primary,
        ),
      ),
    );
  }
}
