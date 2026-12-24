import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/whatsapp_launcher.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../domain/entities/whatsapp_verification.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';
import 'auth_feedback.dart';

Future<void> openVerificationChat(BuildContext context, PendingVerification pending) =>
    WhatsappLauncher.openChat(
      context,
      phone: context.read<AuthBloc>().state.channel.botPhone,
      message: pending.message,
    );

/// Waits until the customer has sent the prepared message to the WhatsApp bot.
/// Checks every few seconds, and right away when the customer returns to the app.
class WhatsappVerificationPanel extends StatefulWidget {
  final PendingVerification pending;
  final bool isLoading;

  const WhatsappVerificationPanel({
    super.key,
    required this.pending,
    required this.isLoading,
  });

  @override
  State<WhatsappVerificationPanel> createState() => _WhatsappVerificationPanelState();
}

class _WhatsappVerificationPanelState extends State<WhatsappVerificationPanel> {
  static const _interval = Duration(seconds: 3);

  late final AppLifecycleListener _lifecycle;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _check();
        _start();
      },
      onHide: _stop,
    );
    _start();
  }

  @override
  void dispose() {
    _stop();
    _lifecycle.dispose();
    super.dispose();
  }

  void _start() {
    _stop();
    _timer = Timer.periodic(_interval, (_) => _check());
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  void _check() {
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
    context.read<AuthBloc>().add(const CheckWhatsappVerificationEvent());
  }

  @override
  Widget build(BuildContext context) {
    final isReset = widget.pending.purpose == VerificationPurpose.passwordReset;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AuthHeading(
          title: 'Verifikasi WhatsApp',
          subtitle: 'Kirim pesan yang sudah kami siapkan dari nomor +${widget.pending.phone}. '
              '${isReset ? 'Setelah itu Anda bisa membuat password baru.' : 'Anda akan masuk otomatis setelahnya.'}',
        ),
        const SizedBox(height: AppSpacing.space6),
        Semantics(
          liveRegion: true,
          child: Row(
            children: [
              const SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryDark),
              ),
              const SizedBox(width: AppSpacing.space3),
              Expanded(
                child: Text(
                  'Menunggu pesan Anda',
                  style: AppTextStyles.bodyMedium.copyWith(color: AppColors.ink),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.space6),
        NinePillButton(
          label: 'Buka WhatsApp',
          leading: TablerIcons.brand_whatsapp,
          onPressed: () => unawaited(openVerificationChat(context, widget.pending)),
        ),
        const SizedBox(height: AppSpacing.space2),
        NinePillButton(
          label: 'Saya sudah mengirim pesan',
          secondary: true,
          isLoading: widget.isLoading,
          onPressed: () => context
              .read<AuthBloc>()
              .add(const CheckWhatsappVerificationEvent(isManual: true)),
        ),
        const SizedBox(height: AppSpacing.space2),
        TextButton(
          onPressed: widget.isLoading
              ? null
              : () => context.read<AuthBloc>().add(const CancelVerificationEvent()),
          child: Text(
            'Gunakan nomor lain',
            style: AppTextStyles.labelMedium.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ],
    );
  }
}

/// Rebuilds on auth changes and opens WhatsApp once when the verification starts.
class AuthStateConsumer extends StatelessWidget {
  final VerificationPurpose purpose;
  final void Function(BuildContext context, AuthState state) onChanged;
  final BlocWidgetBuilder<AuthState> builder;

  const AuthStateConsumer({
    super.key,
    required this.purpose,
    required this.onChanged,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) => BlocListener<AuthBloc, AuthState>(
        listenWhen: (previous, current) =>
            previous.pending != current.pending && current.pendingFor(purpose) != null,
        listener: (context, state) => unawaited(openVerificationChat(context, state.pending!)),
        child: BlocConsumer<AuthBloc, AuthState>(listener: onChanged, builder: builder),
      );
}
