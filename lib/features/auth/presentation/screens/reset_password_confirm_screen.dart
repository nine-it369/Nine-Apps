import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/input_validators.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';
import '../widgets/auth_feedback.dart';

/// SCR-27B-CONFIRM: Buat Password Baru (`POST /auth/password/reset-confirm`).
///
/// Opened once the WhatsApp message has confirmed the phone number.
class ResetPasswordConfirmScreen extends StatefulWidget {
  const ResetPasswordConfirmScreen({super.key});

  @override
  State<ResetPasswordConfirmScreen> createState() =>
      _ResetPasswordConfirmScreenState();
}

class _ResetPasswordConfirmScreenState extends State<ResetPasswordConfirmScreen> {
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  String? _newPasswordError;
  String? _confirmPasswordError;

  @override
  void dispose() {
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    unawaited(HapticFeedback.lightImpact());
    final newPassword = _newPasswordController.text;
    final confirmPassword = _confirmPasswordController.text;

    final passErr = InputValidators.password(newPassword);
    String? confirmErr;
    if (confirmPassword.isEmpty) {
      confirmErr = 'Konfirmasi password wajib diisi';
    } else if (confirmPassword != newPassword) {
      confirmErr = 'Konfirmasi password tidak cocok';
    }

    setState(() {
      _newPasswordError = passErr;
      _confirmPasswordError = confirmErr;
    });

    if (passErr != null || confirmErr != null) return;

    final identifier = context.read<AuthBloc>().state.resetIdentifier;
    if (identifier == null) {
      showAuthSnackBar(context, 'Verifikasi sudah berakhir. Silakan ulangi dari Lupa Password.');
      return;
    }

    context.read<AuthBloc>().add(
          ConfirmPasswordResetEvent(
            identifier: identifier,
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthHeading(
              title: 'Buat password baru',
              subtitle: 'Nomor Anda sudah terverifikasi. Gunakan password yang belum pernah dipakai.',
            ),
            const SizedBox(height: AppSpacing.space6),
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
            NinePillButton(
              label: 'Simpan Password Baru',
              isLoading: state.isLoading,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}
