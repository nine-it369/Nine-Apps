import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/input_validators.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';
import '../widgets/auth_feedback.dart';

/// SCR-27-REG: Register (`screen-auth-register`).
///
/// Step 1 creates the account and sends a WhatsApp OTP; step 2 verifies the
/// OTP and signs the customer in (backend `/auth/register` → `/auth/otp/send`
/// → `/auth/register/verify`).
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
    return BlocConsumer<AuthBloc, AuthState>(
      listener: _onStateChanged,
      builder: (context, state) {
        final otpPhone = state.otpPhone;
        return AuthScaffold(
          title: 'Daftar Akun Baru',
          subtitle: 'Garansi nasional & reward poin',
          trailing: NineButton.obsidian(
            text: 'Masuk',
            size: NineSize.sm,
            trailingIcon: const Icon(TablerIcons.arrow_up_right, size: 14, color: AppColors.primary),
            onPressed: () => closeAuthScreen(context),
          ),
          child: otpPhone == null
              ? _RegisterForm(isLoading: state.isLoading)
              : _OtpVerification(
                  phone: otpPhone,
                  resendAvailableAt: state.otpResendAvailableAt,
                  isLoading: state.isLoading,
                ),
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

  bool _acceptedPrivacy = true;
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
        const AuthCardHeading(
          title: 'Bergabung dengan Nine®',
          subtitle: 'Nikmati garansi digital resmi, booking bengkel & reward poin.',
        ),
        const SizedBox(height: AppSpacing.space4),
        NineInput(
          controller: _nameController,
          label: 'Nama Lengkap',
          placeholder: 'cth: Aditya Pratama',
          leadingIcon: const Icon(TablerIcons.user),
          errorText: _nameError,
          onChanged: (_) => _nameError == null ? null : setState(() => _nameError = null),
        ),
        const SizedBox(height: AppSpacing.space3),
        NinePhoneField(
          controller: _phoneController,
          label: 'Nomor WhatsApp Aktif',
          placeholder: '812-3456-7890',
          errorText: _phoneError,
          onChanged: (_) => _phoneError == null ? null : setState(() => _phoneError = null),
        ),
        const SizedBox(height: AppSpacing.space3),
        _buildEmailLabel(),
        const SizedBox(height: 6),
        NineInput(
          controller: _emailController,
          placeholder: 'nama@email.com',
          keyboardType: TextInputType.emailAddress,
          leadingIcon: const Icon(TablerIcons.mail),
          errorText: _emailError,
          onChanged: (_) => _emailError == null ? null : setState(() => _emailError = null),
        ),
        const SizedBox(height: AppSpacing.space3),
        NinePasswordField(
          controller: _passwordController,
          label: 'Buat Password',
          errorText: _passwordError,
          onChanged: (_) => _passwordError == null ? null : setState(() => _passwordError = null),
        ),
        const SizedBox(height: AppSpacing.space3),
        NineCheckbox(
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
        NineButton.obsidian(
          text: 'Daftar & Kirim Kode OTP',
          block: true,
          size: NineSize.lg,
          loading: widget.isLoading,
          trailingIcon: const Icon(TablerIcons.arrow_right, size: 16, color: AppColors.primary),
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

  Widget _buildEmailLabel() {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Alamat Email',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: AppSpacing.space2),
        const NineStatusPill(
          label: 'Untuk E-Warranty',
          surface: NineStatusSurface.soft,
          borderless: true,
        ),
      ],
    );
  }
}

class _OtpVerification extends StatefulWidget {
  final String phone;
  final DateTime? resendAvailableAt;
  final bool isLoading;

  const _OtpVerification({
    required this.phone,
    required this.resendAvailableAt,
    required this.isLoading,
  });

  @override
  State<_OtpVerification> createState() => _OtpVerificationState();
}

class _OtpVerificationState extends State<_OtpVerification> {
  String _otpCode = '';
  String? _otpError;

  bool get _canResend {
    final availableAt = widget.resendAvailableAt;
    return availableAt == null || !DateTime.now().isBefore(availableAt);
  }

  void _verify([String? completed]) {
    unawaited(HapticFeedback.lightImpact());
    final code = completed ?? _otpCode;
    setState(() => _otpError = InputValidators.otpCode(code));
    if (_otpError != null) return;
    context.read<AuthBloc>().add(VerifyRegistrationOtpEvent(otpCode: code));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthCardHeading(
          title: 'Verifikasi Nomor WhatsApp',
          subtitle: 'Masukkan 6 digit kode OTP yang dikirim ke ${widget.phone}.',
        ),
        const SizedBox(height: AppSpacing.space4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: NineOtpInput(
            autoFocus: false,
            disabled: widget.isLoading,
            errorText: _otpError,
            onChanged: (code) => setState(() {
              _otpCode = code;
              _otpError = null;
            }),
            onCompleted: _verify,
          ),
        ),
        const SizedBox(height: AppSpacing.space3),
        Center(child: _buildResend()),
        const SizedBox(height: AppSpacing.space4),
        NineButton.obsidian(
          text: 'Verifikasi & Masuk',
          block: true,
          size: NineSize.lg,
          loading: widget.isLoading,
          trailingIcon: const Icon(TablerIcons.arrow_right, size: 16, color: AppColors.primary),
          onPressed: _verify,
        ),
        const SizedBox(height: AppSpacing.space2),
        TextButton(
          onPressed: widget.isLoading
              ? null
              : () => context.read<AuthBloc>().add(const CancelPendingRegistrationEvent()),
          child: Text(
            'Ubah Data Pendaftaran',
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResend() {
    final availableAt = widget.resendAvailableAt;
    if (!_canResend && availableAt != null) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: NineCountdownTimer(
          key: ValueKey(availableAt),
          duration: availableAt.difference(DateTime.now()),
          prefixLabel: 'Kirim ulang',
          darkSurface: false,
          onExpired: () => mounted ? setState(() {}) : null,
        ),
      );
    }
    return TextButton(
      onPressed: widget.isLoading
          ? null
          : () => context.read<AuthBloc>().add(const ResendRegistrationOtpEvent()),
      child: Text(
        'Kirim Ulang Kode OTP',
        style: AppTextStyles.labelMedium.copyWith(
          color: AppColors.primaryDark,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
