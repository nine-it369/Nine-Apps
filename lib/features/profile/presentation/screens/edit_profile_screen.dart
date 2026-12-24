import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../blocs/profile_bloc.dart';
import '../blocs/profile_event.dart';
import '../blocs/profile_state.dart';
import '../widgets/account_sub_screen.dart';

/// SCR-26B: Edit Profil.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late String _name;
  late String _email;
  bool _submitted = false;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<ProfileBloc>().state.user;
    _name = user.name;
    _email = user.email ?? '';
  }

  bool get _nameOk => _name.trim().isNotEmpty;
  bool get _emailOk =>
      _email.trim().isEmpty || RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(_email.trim());

  void _save() {
    setState(() => _submitted = true);
    if (!_nameOk || !_emailOk) return;
    setState(() => _isSaving = true);
    final email = _email.trim();
    context.read<ProfileBloc>().add(
          SubmitUpdateProfileEvent(name: _name.trim(), email: email.isEmpty ? null : email),
        );
  }

  void _onProfileChanged(BuildContext context, ProfileState state) {
    // Opened before the profile finished loading: fill in the fields now.
    if (_name.isEmpty && _email.isEmpty && !_submitted && !state.user.isEmpty) {
      setState(() {
        _name = state.user.name;
        _email = state.user.email ?? '';
      });
    }
    if (!_isSaving || state.status == ProfileStatus.loading) return;
    setState(() => _isSaving = false);
    if (state.status == ProfileStatus.success) {
      showAccountMessage(context, 'Profil berhasil diperbarui.');
      Navigator.of(context).pop();
    } else {
      showAccountMessage(context, state.errorMessage ?? 'Perubahan profil belum tersimpan.');
    }
  }

  @override
  Widget build(BuildContext context) {
    const gap = SizedBox(height: 14);
    return BlocConsumer<ProfileBloc, ProfileState>(
      listener: _onProfileChanged,
      builder: (context, state) => AccountSubScreen(
        title: 'Edit Profil',
        subtitle: 'Perbarui identitas akun & kontak utama',
        children: [
          BentoCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NineFieldGroup(
                  label: 'Nama Lengkap',
                  error: _submitted && !_nameOk ? 'Nama lengkap wajib diisi.' : null,
                  child: NineFormField(
                    value: _name,
                    hint: 'Nama lengkap',
                    keyboardType: TextInputType.name,
                    textCapitalization: TextCapitalization.words,
                    hasError: _submitted && !_nameOk,
                    onChanged: (value) => setState(() => _name = value),
                  ),
                ),
                gap,
                NineFieldGroup(
                  label: 'Nomor WhatsApp',
                  helper: 'Dipakai untuk masuk. Hubungi CS bila nomor berganti.',
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 44),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSubtle,
                      borderRadius: AppRadius.squircleRadius,
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            state.user.phone,
                            style: AppTextStyles.labelMedium
                                .copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                        const Icon(TablerIcons.lock, size: 15, color: AppColors.textMuted),
                      ],
                    ),
                  ),
                ),
                gap,
                NineFieldGroup(
                  label: 'Alamat Email',
                  error: _submitted && !_emailOk ? 'Format email belum benar.' : null,
                  child: NineFormField(
                    value: _email,
                    hint: 'nama@email.com',
                    keyboardType: TextInputType.emailAddress,
                    hasError: _submitted && !_emailOk,
                    onChanged: (value) => setState(() => _email = value),
                  ),
                ),
              ],
            ),
          ),
          gap,
          BentoCard(
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceSubtle,
                    borderRadius: AppRadius.squircleRadius,
                  ),
                  child: const Icon(TablerIcons.lock, size: 18, color: AppColors.ink),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Keamanan Akun & Password',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Perbarui kata sandi login Anda',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  width: 84,
                  child: NinePillButton(
                    label: 'Ubah',
                    trailing: TablerIcons.chevron_right,
                    secondary: true,
                    height: 36,
                    onPressed: () => unawaited(context.push(RouteNames.changePassword)),
                  ),
                ),
              ],
            ),
          ),
          gap,
          NinePillButton(
            label: 'Simpan Perubahan',
            isLoading: _isSaving,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
