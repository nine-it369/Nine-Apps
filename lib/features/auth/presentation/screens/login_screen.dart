import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/input_validators.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';
import '../widgets/auth_feedback.dart';

/// SCR-27: Login (`screen-auth-whatsapp`) — WhatsApp number + password.
///
/// Google sign-in is intentionally not offered yet: the backend only supports
/// the web OAuth redirect flow, which cannot verify identity from the app.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _rememberDevice = true;
  String? _phoneError;
  String? _passwordError;

  @override
  void dispose() {
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _openRoute(String route) {
    unawaited(HapticFeedback.lightImpact());
    context.read<AuthBloc>().add(const ClearAuthFeedbackEvent());
    unawaited(GoRouter.maybeOf(context)?.push(route));
  }

  void _submit() {
    unawaited(HapticFeedback.lightImpact());
    final phone = InputValidators.withLocalPrefix(_phoneController.text);
    final password = _passwordController.text;

    setState(() {
      _phoneError = InputValidators.phone(phone);
      _passwordError = InputValidators.required(password, 'Password akun wajib diisi');
    });
    if (_phoneError != null || _passwordError != null) return;

    context.read<AuthBloc>().add(LoginWithPhonePasswordEvent(
          phone: InputValidators.normalizePhoneForBackend(phone),
          password: password,
          rememberDevice: _rememberDevice,
        ));
  }

  void _onStateChanged(BuildContext context, AuthState state) {
    if (state.status == AuthStatus.authenticated) {
      showAuthSnackBar(context, 'Selamat datang kembali, ${state.user?.name ?? ''}!', success: true);
      closeAuthScreen(context);
    } else {
      showAuthFeedback(context, state);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: _onStateChanged,
      builder: (context, state) => AuthScaffold(
        title: 'Masuk ke Akun Nine',
        subtitle: 'Garansi nasional & super-app',
        trailing: NineButton.obsidian(
          text: 'Daftar',
          size: NineSize.sm,
          trailingIcon: const Icon(TablerIcons.arrow_up_right, size: 14, color: AppColors.primary),
          onPressed: () => _openRoute(RouteNames.register),
        ),
        child: _buildForm(state.isLoading),
      ),
    );
  }

  Widget _buildForm(bool isLoading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const AuthCardHeading(
          title: 'Selamat Datang Kembali',
          subtitle: 'Masuk dengan nomor WhatsApp dan kata sandi akun Nine Anda.',
        ),
        const SizedBox(height: AppSpacing.space4),
        NinePhoneField(
          controller: _phoneController,
          placeholder: '812-3456-7890',
          errorText: _phoneError,
          onChanged: (_) => _phoneError == null ? null : setState(() => _phoneError = null),
        ),
        const SizedBox(height: AppSpacing.space3),
        _buildPasswordLabel(),
        const SizedBox(height: 6),
        NinePasswordField(
          controller: _passwordController,
          label: null,
          placeholder: 'Masukkan password akun Anda',
          showStrengthBar: false,
          errorText: _passwordError,
          onChanged: (_) => _passwordError == null ? null : setState(() => _passwordError = null),
          onSubmitted: (_) => _submit(),
        ),
        const SizedBox(height: AppSpacing.space2),
        NineCheckbox(
          value: _rememberDevice,
          label: 'Ingat perangkat ini',
          onChanged: (val) => setState(() => _rememberDevice = val),
        ),
        const SizedBox(height: AppSpacing.space4),
        NineButton.obsidian(
          text: 'Masuk ke Akun',
          block: true,
          size: NineSize.lg,
          loading: isLoading,
          trailingIcon: const Icon(TablerIcons.arrow_right, size: 16, color: AppColors.primary),
          onPressed: _submit,
        ),
        const SizedBox(height: AppSpacing.space4),
        AuthFooterLink(
          question: 'Belum punya akun Nine?',
          action: 'Daftar Sekarang',
          onTap: () => _openRoute(RouteNames.register),
        ),
      ],
    );
  }

  Widget _buildPasswordLabel() {
    return Row(
      children: [
        Expanded(
          child: Text(
            'Password Akun',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        const SizedBox(width: AppSpacing.space2),
        GestureDetector(
          onTap: () => _openRoute(RouteNames.forgotPassword),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Text(
              'Lupa Password?',
              style: AppTextStyles.bodySmall.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
