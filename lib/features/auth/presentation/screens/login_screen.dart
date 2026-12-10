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
import '../widgets/google_account_picker_sheet.dart';

enum _LoginTab { password, whatsappOtp }

/// SCR-27: Login Screen (`screen-auth-whatsapp`)
/// Supports Password & WhatsApp OTP tabs, Google account chooser, remember device,
/// and links to Register & Forgot Password using `package:nine_ui_app`.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  final _otpPhoneController = TextEditingController();

  _LoginTab _activeTab = _LoginTab.password;
  bool _rememberDevice = true;
  bool _otpRequested = false;
  String _otpCode = '';

  String? _identifierError;
  String? _passwordError;
  String? _otpPhoneError;
  String? _otpCodeError;

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    _otpPhoneController.dispose();
    super.dispose();
  }

  void _handleBack() {
    HapticFeedback.lightImpact();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      if (router.canPop()) {
        router.pop();
      } else {
        router.go(RouteNames.profile);
      }
    } else if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  void _navigateTo(String route) {
    HapticFeedback.lightImpact();
    context.read<AuthBloc>().add(const ClearAuthFeedbackEvent());
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push(route);
    }
  }

  void _submitPasswordLogin() {
    HapticFeedback.lightImpact();
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;

    final idErr = InputValidators.phoneOrEmail(identifier);
    final passErr = InputValidators.required(password, 'Password akun wajib diisi');

    setState(() {
      _identifierError = idErr;
      _passwordError = passErr;
    });

    if (idErr != null || passErr != null) return;

    final normalized = identifier.contains('@')
        ? identifier
        : InputValidators.normalizePhoneForBackend(identifier);

    context.read<AuthBloc>().add(
          LoginWithPhonePasswordEvent(
            phone: normalized,
            password: password,
            rememberDevice: _rememberDevice,
          ),
        );
  }

  void _requestOtp() {
    HapticFeedback.lightImpact();
    final rawPhone = _otpPhoneController.text.trim();
    final fullPhone = rawPhone.startsWith('0') || rawPhone.startsWith('62')
        ? rawPhone
        : '0$rawPhone';
    final phoneErr = InputValidators.phone(fullPhone);

    setState(() {
      _otpPhoneError = phoneErr;
      _otpCodeError = null;
    });
    if (phoneErr != null) return;

    context.read<AuthBloc>().add(
          RequestWhatsAppOtpEvent(
            phone: InputValidators.normalizePhoneForBackend(fullPhone),
          ),
        );
  }

  void _verifyOtp([String? completedCode]) {
    HapticFeedback.lightImpact();
    final code = completedCode ?? _otpCode;
    final codeErr = InputValidators.otpCode(code);
    setState(() => _otpCodeError = codeErr);
    if (codeErr != null) return;

    final rawPhone = _otpPhoneController.text.trim();
    final fullPhone = rawPhone.startsWith('0') || rawPhone.startsWith('62')
        ? rawPhone
        : '0$rawPhone';

    context.read<AuthBloc>().add(
          VerifyWhatsAppOtpEvent(
            phone: InputValidators.normalizePhoneForBackend(fullPhone),
            otpCode: code,
            rememberDevice: _rememberDevice,
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listener: (context, state) {
        if (state.status == AuthStatus.authenticated) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.successText,
              content: Text(
                'Selamat datang kembali, ${state.user?.name ?? "Pelanggan Nine"}!',
              ),
            ),
          );
          final router = GoRouter.maybeOf(context);
          if (router != null) {
            if (router.canPop()) {
              router.pop();
            } else {
              router.go(RouteNames.profile);
            }
          }
        } else if (state.status == AuthStatus.otpSent) {
          setState(() => _otpRequested = true);
          if (state.infoMessage != null) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                backgroundColor: AppColors.obsidian,
                content: Text(state.infoMessage!),
              ),
            );
          }
        } else if (state.status == AuthStatus.error && state.errorMessage != null) {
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
                    title: 'Masuk ke Akun Nine',
                    subtitle: 'Garansi nasional & super-app',
                    onBackPressed: _handleBack,
                    trailing: NineButton.obsidian(
                      text: 'Daftar',
                      size: NineSize.sm,
                      trailingIcon: const Icon(
                        TablerIcons.arrow_up_right,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      onPressed: () => _navigateTo(RouteNames.register),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.space4),
                  NineCard(
                    radius: NineCardRadius.bento,
                    padding: NineCardPadding.lg,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Selamat Datang Kembali',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.h2.copyWith(fontSize: 18),
                        ),
                        const SizedBox(height: AppSpacing.space1),
                        Text(
                          'Masuk dengan kata sandi atau verifikasi cepat via WhatsApp OTP.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.space4),
                        NineSegmentedControl<_LoginTab>(
                          selectedValue: _activeTab,
                          size: NineSize.sm,
                          options: const [
                            NineSegmentOption(
                              value: _LoginTab.password,
                              label: 'Password',
                              icon: TablerIcons.lock,
                            ),
                            NineSegmentOption(
                              value: _LoginTab.whatsappOtp,
                              label: 'WhatsApp OTP',
                              icon: TablerIcons.brand_whatsapp,
                            ),
                          ],
                          onChanged: (tab) {
                            HapticFeedback.lightImpact();
                            setState(() => _activeTab = tab);
                          },
                        ),
                        const SizedBox(height: AppSpacing.space4),
                        if (_activeTab == _LoginTab.password)
                          _buildPasswordForm(isLoading)
                        else
                          _buildWhatsAppOtpForm(isLoading),
                        const SizedBox(height: AppSpacing.space4),
                        Row(
                          children: [
                            const Expanded(child: Divider(color: AppColors.border)),
                            Flexible(
                              flex: 0,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.space3,
                                ),
                                child: Text(
                                  'ATAU MASUK LEBIH CEPAT',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTextStyles.caption.copyWith(
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textSecondary,
                                    letterSpacing: 0.6,
                                  ),
                                ),
                              ),
                            ),
                            const Expanded(child: Divider(color: AppColors.border)),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.space3),
                        NineButton.secondary(
                          text: 'Lanjutkan dengan Akun Google',
                          block: true,
                          size: NineSize.md,
                          rounded: NineRounded.squircle,
                          disabled: isLoading,
                          leadingIcon: const Icon(
                            TablerIcons.brand_google,
                            size: 18,
                            color: AppColors.info,
                          ),
                          onPressed: () {
                            HapticFeedback.lightImpact();
                            showGoogleAccountPickerSheet(context, mode: 'login');
                          },
                        ),
                        const SizedBox(height: AppSpacing.space4),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 4,
                          children: [
                            Text(
                              'Belum punya akun Nine?',
                              style: AppTextStyles.bodySmall.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => _navigateTo(RouteNames.register),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                  horizontal: 2,
                                ),
                                child: Text(
                                  'Daftar Sekarang',
                                  style: AppTextStyles.labelMedium.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ),
                          ],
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

  Widget _buildPasswordForm(bool isLoading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NineInput(
          controller: _identifierController,
          label: 'Nomor Handphone atau Email',
          placeholder: '0812-xxxx-xxxx atau nama@email.com',
          keyboardType: TextInputType.emailAddress,
          leadingIcon: const Icon(TablerIcons.device_mobile),
          errorText: _identifierError,
          onChanged: (_) {
            if (_identifierError != null) {
              setState(() => _identifierError = null);
            }
          },
        ),
        const SizedBox(height: AppSpacing.space3),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                'Password Akun',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.labelMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.space2),
            GestureDetector(
              onTap: () => _navigateTo(RouteNames.forgotPassword),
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
        ),
        const SizedBox(height: 6),
        NinePasswordField(
          controller: _passwordController,
          label: null,
          placeholder: 'Masukkan password akun Anda',
          showStrengthBar: false,
          errorText: _passwordError,
          onChanged: (_) {
            if (_passwordError != null) {
              setState(() => _passwordError = null);
            }
          },
          onSubmitted: (_) => _submitPasswordLogin(),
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
          trailingIcon: const Icon(
            TablerIcons.arrow_right,
            size: 16,
            color: AppColors.primary,
          ),
          onPressed: _submitPasswordLogin,
        ),
      ],
    );
  }

  Widget _buildWhatsAppOtpForm(bool isLoading) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NinePhoneField(
          controller: _otpPhoneController,
          label: 'Nomor WhatsApp Aktif',
          placeholder: '812-3456-7890',
          errorText: _otpPhoneError,
          onChanged: (_) {
            if (_otpPhoneError != null) {
              setState(() => _otpPhoneError = null);
            }
          },
        ),
        if (_otpRequested) ...[
          const SizedBox(height: AppSpacing.space4),
          Container(
            padding: const EdgeInsets.all(AppSpacing.space3),
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: AppRadius.squircleRadius,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                Text(
                  'Masukkan 6 Digit Kode OTP WhatsApp',
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.space3),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: NineOtpInput(
                    length: 6,
                    autoFocus: false,
                    disabled: isLoading,
                    errorText: _otpCodeError,
                    onChanged: (code) => setState(() {
                      _otpCode = code;
                      _otpCodeError = null;
                    }),
                    onCompleted: (code) {
                      setState(() => _otpCode = code);
                      _verifyOtp(code);
                    },
                  ),
                ),
                const SizedBox(height: AppSpacing.space2),
                TextButton(
                  onPressed: isLoading ? null : _requestOtp,
                  child: Text(
                    'Kirim Ulang Kode OTP',
                    style: AppTextStyles.labelMedium.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.space2),
        NineCheckbox(
          value: _rememberDevice,
          label: 'Ingat perangkat ini',
          onChanged: (val) => setState(() => _rememberDevice = val),
        ),
        const SizedBox(height: AppSpacing.space4),
        NineButton.obsidian(
          text: _otpRequested ? 'Verifikasi & Masuk' : 'Kirim Kode OTP WhatsApp',
          block: true,
          size: NineSize.lg,
          loading: isLoading,
          trailingIcon: const Icon(
            TablerIcons.arrow_right,
            size: 16,
            color: AppColors.primary,
          ),
          onPressed: _otpRequested ? () => _verifyOtp() : _requestOtp,
        ),
      ],
    );
  }
}
