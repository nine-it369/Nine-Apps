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
import '../widgets/google_account_picker_sheet.dart';

/// SCR-27-REG: Register Account Screen (`screen-auth-register`)
/// Replicates D:\Q4 Planning\design\src\modules\settings\settings.template.html
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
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

  void _goBackToLogin() {
    HapticFeedback.lightImpact();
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

  void _submitRegister() {
    HapticFeedback.lightImpact();
    final name = _nameController.text.trim();
    final rawPhone = _phoneController.text.trim();
    final fullPhone = rawPhone.isEmpty
        ? ''
        : (rawPhone.startsWith('0') || rawPhone.startsWith('62')
            ? rawPhone
            : '0$rawPhone');
    final email = _emailController.text.trim();
    final password = _passwordController.text;

    final nameErr = InputValidators.name(name);
    final phoneErr = InputValidators.phone(fullPhone);
    final emailErr = InputValidators.email(email, required: true);
    final passErr = InputValidators.password(password, minLength: 8);
    final privacyErr = _acceptedPrivacy
        ? null
        : 'Anda wajib menyetujui Syarat & Ketentuan serta Kebijakan Privasi Nine®';

    setState(() {
      _nameError = nameErr;
      _phoneError = phoneErr;
      _emailError = emailErr;
      _passwordError = passErr;
      _privacyError = privacyErr;
    });

    if (nameErr != null ||
        phoneErr != null ||
        emailErr != null ||
        passErr != null ||
        privacyErr != null) {
      return;
    }

    context.read<AuthBloc>().add(
          RegisterCustomerEvent(
            name: name,
            phone: InputValidators.normalizePhoneForBackend(fullPhone),
            password: password,
            email: email,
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
                'Akun berhasil dibuat! Selamat datang, ${state.user?.name ?? "Pelanggan Nine"}.',
              ),
            ),
          );
          final router = GoRouter.maybeOf(context);
          if (router != null) {
            router.go(RouteNames.profile);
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
                    title: 'Daftar Akun Baru',
                    subtitle: 'Garansi nasional & reward poin',
                    onBackPressed: _goBackToLogin,
                    trailing: NineButton.obsidian(
                      text: 'Masuk',
                      size: NineSize.sm,
                      trailingIcon: const Icon(
                        TablerIcons.arrow_up_right,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      onPressed: _goBackToLogin,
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
                          'Bergabung dengan Nine®',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.h2.copyWith(fontSize: 18),
                        ),
                        const SizedBox(height: AppSpacing.space1),
                        Text(
                          'Nikmati garansi digital resmi, booking bengkel & reward poin.',
                          textAlign: TextAlign.center,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.space4),
                        NineInput(
                          controller: _nameController,
                          label: 'Nama Lengkap',
                          placeholder: 'cth: Aditya Pratama',
                          leadingIcon: const Icon(TablerIcons.user),
                          errorText: _nameError,
                          onChanged: (_) {
                            if (_nameError != null) {
                              setState(() => _nameError = null);
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.space3),
                        NinePhoneField(
                          controller: _phoneController,
                          label: 'Nomor Handphone Aktif',
                          placeholder: '812-3456-7890',
                          countryCode: '+62',
                          errorText: _phoneError,
                          onChanged: (_) {
                            if (_phoneError != null) {
                              setState(() => _phoneError = null);
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.space3),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                'Alamat Email',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTextStyles.labelMedium.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.space2),
                            const NineStatusPill(
                              label: 'Untuk E-Warranty',
                              tone: NineTone.green,
                              surface: NineStatusSurface.soft,
                              borderless: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        NineInput(
                          controller: _emailController,
                          label: null,
                          placeholder: 'nama@email.com',
                          keyboardType: TextInputType.emailAddress,
                          leadingIcon: const Icon(TablerIcons.mail),
                          errorText: _emailError,
                          onChanged: (_) {
                            if (_emailError != null) {
                              setState(() => _emailError = null);
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.space3),
                        NinePasswordField(
                          controller: _passwordController,
                          label: 'Buat Password',
                          placeholder: 'Minimal 8 karakter',
                          showStrengthBar: true,
                          errorText: _passwordError,
                          onChanged: (_) {
                            if (_passwordError != null) {
                              setState(() => _passwordError = null);
                            }
                          },
                        ),
                        const SizedBox(height: AppSpacing.space3),
                        NineCheckbox(
                          value: _acceptedPrivacy,
                          label:
                              'Saya menyetujui Syarat & Ketentuan serta Kebijakan Privasi Nine®.',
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
                          text: 'Daftar Akun Baru',
                          block: true,
                          size: NineSize.lg,
                          loading: isLoading,
                          trailingIcon: const Icon(
                            TablerIcons.arrow_right,
                            size: 16,
                            color: AppColors.primary,
                          ),
                          onPressed: _submitRegister,
                        ),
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
                                  'ATAU DAFTAR CEPAT',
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
                          text: 'Daftar dengan Akun Google',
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
                            showGoogleAccountPickerSheet(context, mode: 'register');
                          },
                        ),
                        const SizedBox(height: AppSpacing.space4),
                        Wrap(
                          alignment: WrapAlignment.center,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 4,
                          children: [
                            Text(
                              'Sudah memiliki akun Nine?',
                              style: AppTextStyles.bodySmall.copyWith(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            GestureDetector(
                              onTap: _goBackToLogin,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 6,
                                  horizontal: 2,
                                ),
                                child: Text(
                                  'Masuk di sini',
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
}
