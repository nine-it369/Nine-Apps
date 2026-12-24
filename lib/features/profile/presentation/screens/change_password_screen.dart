import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../blocs/profile_bloc.dart';
import '../blocs/profile_event.dart';
import '../blocs/profile_state.dart';
import '../widgets/account_sub_screen.dart';

/// Ubah Password. There is no "current password" field because the backend
/// does not check one: the signed-in session authorises the change.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  String _password = '';
  String _confirmation = '';
  bool _submitted = false;
  bool _isSaving = false;

  bool get _passwordOk =>
      _password.length >= 8 &&
      _password.contains(RegExp('[A-Za-z]')) &&
      _password.contains(RegExp(r'\d'));
  bool get _confirmationOk => _confirmation == _password;

  /// 0 (empty) to 4 (very strong).
  int get _strength => [
        _password.length >= 8,
        _password.contains(RegExp('[a-z]')) && _password.contains(RegExp('[A-Z]')),
        _password.contains(RegExp(r'\d')),
        _password.length >= 12 || _password.contains(RegExp(r'[^A-Za-z0-9]')),
      ].where((passed) => passed).length;

  void _save() {
    setState(() => _submitted = true);
    if (!_passwordOk || !_confirmationOk) return;
    setState(() => _isSaving = true);
    context.read<ProfileBloc>().add(SubmitChangePasswordEvent(newPassword: _password));
  }

  void _onProfileChanged(BuildContext context, ProfileState state) {
    if (!_isSaving || state.status == ProfileStatus.loading) return;
    setState(() => _isSaving = false);
    if (state.status == ProfileStatus.success) {
      showAccountMessage(context, 'Kata sandi berhasil diperbarui.');
      Navigator.of(context).pop();
    } else {
      showAccountMessage(context, state.errorMessage ?? 'Kata sandi belum berhasil diubah.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProfileBloc, ProfileState>(
      listener: _onProfileChanged,
      child: AccountSubScreen(
        title: 'Ubah Password',
        subtitle: 'Perbarui keamanan akun Nine Anda',
        children: [
          BentoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Keamanan Sandi Akun',
                  style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  'Minimal 8 karakter dengan kombinasi huruf dan angka.',
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                ),
                const Divider(height: 25, color: AppColors.borderSubtle),
                NineFieldGroup(
                  label: 'Password Baru',
                  error: _submitted && !_passwordOk
                      ? 'Minimal 8 karakter, berisi huruf dan angka.'
                      : null,
                  child: NineFormField(
                    value: _password,
                    hint: 'Minimal 8 karakter',
                    icon: TablerIcons.lock,
                    iconColor: AppColors.textSecondary,
                    isPassword: true,
                    hasError: _submitted && !_passwordOk,
                    onChanged: (value) => setState(() => _password = value),
                  ),
                ),
                if (_password.isNotEmpty) _StrengthMeter(_strength),
                const SizedBox(height: 16),
                NineFieldGroup(
                  label: 'Konfirmasi Password Baru',
                  error: _submitted && !_confirmationOk
                      ? 'Konfirmasi password tidak cocok.'
                      : null,
                  child: NineFormField(
                    value: _confirmation,
                    hint: 'Ulangi password baru',
                    icon: TablerIcons.lock_check,
                    iconColor: AppColors.textSecondary,
                    isPassword: true,
                    hasError: _submitted && !_confirmationOk,
                    onChanged: (value) => setState(() => _confirmation = value),
                  ),
                ),
                const SizedBox(height: 20),
                NinePillButton(
                  label: 'Simpan Password Baru',
                  leading: TablerIcons.device_floppy,
                  isLoading: _isSaving,
                  onPressed: _save,
                ),
                const SizedBox(height: 8),
                NinePillButton(
                  label: 'Batal',
                  secondary: true,
                  height: 44,
                  onPressed: () => unawaited(Navigator.of(context).maybePop()),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StrengthMeter extends StatelessWidget {
  final int strength;

  const _StrengthMeter(this.strength);

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (strength) {
      <= 1 => ('Lemah', AppColors.dangerText),
      2 => ('Cukup', AppColors.warningText),
      _ => ('Kuat', AppColors.successText),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          for (var step = 1; step <= 4; step++) ...[
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: step <= strength ? AppColors.primary : AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Text(label, style: AppTextStyles.tabularXs.copyWith(color: color)),
        ],
      ),
    );
  }
}
