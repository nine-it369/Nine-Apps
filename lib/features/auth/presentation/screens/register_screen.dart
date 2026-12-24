import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/input_validators.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';
import '../widgets/auth_feedback.dart';
import '../widgets/whatsapp_verification_panel.dart';
import '../../domain/entities/whatsapp_verification.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';

/// SCR-27-REG: Register (`screen-auth-register`).
///
/// The form opens a registration, then WhatsApp opens with a prepared message.
/// Once the bot has received it the customer is signed in, like on the website.
class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  void _onStateChanged(BuildContext context, AuthState state) {
    if (state.status == AuthStatus.authenticated) {
      showAuthSnackBar(context, 'Akun berhasil dibuat. Selamat datang, ${state.user?.name ?? ''}!',
          success: true);
      closeAuthScreen(context);
    } else {
      showAuthFeedback(context, state);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthStateConsumer(
      purpose: VerificationPurpose.register,
      onChanged: _onStateChanged,
      builder: (context, state) {
        final pending = state.pendingFor(VerificationPurpose.register);
        return AuthScaffold(
          child: pending == null
              ? _RegisterForm(isLoading: state.isLoading)
              : WhatsappVerificationPanel(pending: pending, isLoading: state.isLoading),
        );
      },
    );
  }
}

class _RegisterForm extends StatefulWidget {
  final bool isLoading;

  const _RegisterForm({required this.isLoading});

  @override
  State<_RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends State<_RegisterForm> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _acceptedPrivacy = false;
  String? _nameError;
  String? _phoneError;
  String? _emailError;
  String? _passwordError;
  String? _privacyError;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    unawaited(HapticFeedback.lightImpact());
    final name = _nameController.text.trim();
    final phone = InputValidators.withLocalPrefix(_phoneController.text);
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _nameError = InputValidators.name(name);
      _phoneError = InputValidators.phone(phone);
      _emailError = InputValidators.email(email, required: true);
      _passwordError = InputValidators.password(password);
      _privacyError = _acceptedPrivacy
          ? null
          : 'Anda wajib menyetujui Syarat & Ketentuan serta Kebijakan Privasi Nine®';
    });
    final hasError = [_nameError, _phoneError, _emailError, _passwordError, _privacyError]
        .any((e) => e != null);
    if (hasError) return;

    context.read<AuthBloc>().add(RegisterCustomerEvent(
          name: name,
          phone: InputValidators.normalizePhoneForBackend(phone),
          password: password,
          email: email,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AuthHeading(
          title: 'Buat akun Nine',
          subtitle: 'Satu akun untuk belanja, booking bengkel, dan garansi.',
        ),
        const SizedBox(height: AppSpacing.space6),
        AuthField(
          controller: _nameController,
          label: 'Nama Lengkap',
          hint: 'cth: Aditya Pratama',
          icon: TablerIcons.user,
          error: _nameError,
          autofillHints: const [AutofillHints.name],
          onChanged: (_) => _nameError == null ? null : setState(() => _nameError = null),
        ),
        const SizedBox(height: AppSpacing.space3),
        AuthField(
          controller: _phoneController,
          label: 'Nomor WhatsApp Aktif',
          hint: '812-3456-7890',
          isPhone: true,
          error: _phoneError,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          onChanged: (_) => _phoneError == null ? null : setState(() => _phoneError = null),
        ),
        const SizedBox(height: AppSpacing.space3),
        AuthField(
          controller: _emailController,
          label: 'Alamat Email',
          trailing: Text(
            'Untuk E-Warranty',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
          ),
          hint: 'nama@email.com',
          icon: TablerIcons.mail,
          error: _emailError,
          autofillHints: const [AutofillHints.email],
          onChanged: (_) => _emailError == null ? null : setState(() => _emailError = null),
        ),
        const SizedBox(height: AppSpacing.space3),
        AuthField(
          controller: _passwordController,
          label: 'Buat Password',
          hint: 'Minimal 8 karakter',
          isPassword: true,
          error: _passwordError,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: (_) => _passwordError == null ? null : setState(() => _passwordError = null),
        ),
        const SizedBox(height: AppSpacing.space2),
        AuthPasswordStrength(_passwordController),
        const SizedBox(height: AppSpacing.space3),
        AuthCheckbox(
          value: _acceptedPrivacy,
          label: 'Saya menyetujui Syarat & Ketentuan serta Kebijakan Privasi Nine®.',
          onChanged: (val) => setState(() {
            _acceptedPrivacy = val;
            if (val) _privacyError = null;
          }),
        ),
        if (_privacyError != null) ...[
          const SizedBox(height: 4),
          Text(
            _privacyError!,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.dangerText,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.space4),
        NinePillButton(
          label: 'Daftar dengan WhatsApp',
          leading: TablerIcons.brand_whatsapp,
          isLoading: widget.isLoading,
          onPressed: _submit,
        ),
        const SizedBox(height: AppSpacing.space4),
        AuthFooterLink(
          question: 'Sudah memiliki akun Nine?',
          action: 'Masuk di sini',
          onTap: () => closeAuthScreen(context),
        ),
      ],
    );
  }
}
