import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/utils/input_validators.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/whatsapp_verification.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';
import '../widgets/auth_feedback.dart';
import '../widgets/whatsapp_verification_panel.dart';

/// SCR-27B: Lupa Password (`screen-auth-forgot-password`).
///
/// The reset is confirmed by a WhatsApp message from the account's own number,
/// so only a phone number can be used here, like on the website.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _phoneController = TextEditingController();
  String? _phoneError;

  @override
  void dispose() {
    _phoneController.dispose();
    super.dispose();
  }

  void _submit() {
    unawaited(HapticFeedback.lightImpact());
    final phone = InputValidators.withLocalPrefix(_phoneController.text);
    setState(() => _phoneError = InputValidators.phone(phone));
    if (_phoneError != null) return;

    context
        .read<AuthBloc>()
        .add(RequestPasswordResetEvent(InputValidators.normalizePhoneForBackend(phone)));
  }

  void _onStateChanged(BuildContext context, AuthState state) {
    if (state.status == AuthStatus.passwordResetVerified) {
      unawaited(GoRouter.maybeOf(context)?.pushReplacement(RouteNames.resetPasswordConfirm));
    } else {
      showAuthFeedback(context, state);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthStateConsumer(
      purpose: VerificationPurpose.passwordReset,
      onChanged: _onStateChanged,
      builder: (context, state) => AuthScaffold(
        child: switch (state.pendingFor(VerificationPurpose.passwordReset)) {
          final pending? =>
            WhatsappVerificationPanel(pending: pending, isLoading: state.isLoading),
          null => _buildForm(state.isLoading),
        },
      ),
    );
  }

  Widget _buildForm(bool isLoading) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const AuthHeading(
            title: 'Lupa password?',
            subtitle: 'Kami pastikan dulu nomor ini milik Anda lewat WhatsApp.',
          ),
          const SizedBox(height: AppSpacing.space6),
          AuthField(
            controller: _phoneController,
            label: 'Nomor WhatsApp',
            hint: '812-3456-7890',
            isPhone: true,
            error: _phoneError,
            autofillHints: const [AutofillHints.telephoneNumberNational],
            onChanged: (_) => _phoneError == null ? null : setState(() => _phoneError = null),
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: AppSpacing.space6),
          NinePillButton(
            label: 'Verifikasi dengan WhatsApp',
            leading: TablerIcons.brand_whatsapp,
            isLoading: isLoading,
            onPressed: _submit,
          ),
        ],
      );
}
