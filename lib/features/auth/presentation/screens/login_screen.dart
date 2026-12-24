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
import '../../../../core/utils/input_validators.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';
import '../widgets/auth_feedback.dart';
import '../../../../shared/widgets/controls/text_link.dart';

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
        AuthField(
          controller: _phoneController,
          label: 'Nomor WhatsApp',
          hint: '812-3456-7890',
          isPhone: true,
          error: _phoneError,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          onChanged: (_) => _phoneError == null ? null : setState(() => _phoneError = null),
        ),
        const SizedBox(height: AppSpacing.space3),
        AuthField(
          controller: _passwordController,
          label: 'Password Akun',
          hint: 'Masukkan password akun Anda',
          isPassword: true,
          error: _passwordError,
          autofillHints: const [AutofillHints.password],
          onChanged: (_) => _passwordError == null ? null : setState(() => _passwordError = null),
          onSubmitted: (_) => _submit(),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextLink(
            'Lupa Password?',
            color: AppColors.textSecondary,
            onTap: () => _openRoute(RouteNames.forgotPassword),
          ),
        ),
        AuthCheckbox(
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
}
