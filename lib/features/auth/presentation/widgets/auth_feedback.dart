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
import '../../domain/entities/whatsapp_verification.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';
import '../../../../shared/widgets/controls/text_link.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../../core/theme/app_radius.dart';

/// Shared building blocks for the Login, Register and Forgot Password screens.

void showAuthSnackBar(BuildContext context, String message, {bool success = false}) {
  if (success) unawaited(HapticFeedback.successNotification());
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: success ? AppColors.successText : AppColors.obsidian,
      content: Text(message),
    ),
  );
}

/// Shows the one-shot error or info message carried by [state], if any.
void showAuthFeedback(BuildContext context, AuthState state) {
  final error = state.errorMessage;
  final info = state.infoMessage;
  if (error != null) {
    unawaited(HapticFeedback.errorNotification());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: AppColors.dangerText, content: Text(error)),
    );
  } else if (info != null) {
    showAuthSnackBar(context, info);
  }
}

/// Opens an auth screen for [channel], which decides the server and WhatsApp bot.
/// Completes when the customer comes back, signed in or not.
Future<void> openAuthScreen(
  BuildContext context, {
  required AuthChannel channel,
  String route = RouteNames.login,
}) async {
  context.read<AuthBloc>().add(OpenAuthEvent(channel));
  await context.push(route);
}

/// Leaves the auth flow: back to the previous screen, or to Profile.
void closeAuthScreen(BuildContext context) {
  unawaited(HapticFeedback.lightImpact());
  context.read<AuthBloc>().add(const ClearAuthFeedbackEvent());
  final router = GoRouter.maybeOf(context);
  if (router == null) {
    unawaited(Navigator.of(context).maybePop());
  } else if (router.canPop()) {
    router.pop();
  } else {
    router.go(RouteNames.profile);
  }
}

class AuthScaffold extends StatelessWidget {
  final Widget? trailing;
  final Widget child;

  const AuthScaffold({
    super.key,
    required this.child,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  NineSquareIconButton(
                    icon: TablerIcons.chevron_left,
                    tooltip: 'Kembali',
                    onPressed: () => closeAuthScreen(context),
                  ),
                  ?trailing,
                ],
              ),
              const SizedBox(height: AppSpacing.space6),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class AuthHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const AuthHeading({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: AppTextStyles.h1),
        const SizedBox(height: AppSpacing.space2),
        Text(
          subtitle,
          style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class AuthFooterLink extends StatelessWidget {
  final String question;
  final String action;
  final VoidCallback onTap;

  const AuthFooterLink({
    super.key,
    required this.question,
    required this.action,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 4,
      children: [
        Text(
          question,
          style: AppTextStyles.bodyCompact.copyWith(color: AppColors.textSecondary),
        ),
        TextLink(action, onTap: onTap),
      ],
    );
  }
}

/// Checkbox whose whole row can be tapped, 48px tall.
class AuthCheckbox extends StatelessWidget {
  final bool value;
  final String label;
  final ValueChanged<bool> onChanged;

  const AuthCheckbox({
    super.key,
    required this.value,
    required this.label,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      checked: value,
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: AppRadius.smRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Icon(
                value ? TablerIcons.square_check_filled : TablerIcons.square,
                size: 22,
                color: value ? AppColors.ink : AppColors.textMuted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.bodyCompact.copyWith(color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Labelled input of the auth screens.
class AuthField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final IconData? icon;

  /// Shows the +62 prefix and accepts digits only.
  final bool isPhone;
  final bool isPassword;
  final Widget? trailing;
  final String? error;
  final Iterable<String>? autofillHints;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;

  const AuthField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    required this.onChanged,
    this.icon,
    this.isPhone = false,
    this.isPassword = false,
    this.trailing,
    this.error,
    this.autofillHints,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return NineFieldGroup(
      label: label,
      trailing: trailing,
      error: error,
      child: NineFormField(
        controller: controller,
        hint: hint,
        semanticLabel: label,
        icon: isPassword ? TablerIcons.lock : icon,
        prefix: isPhone ? const NineTinyPill('+62') : null,
        keyboardType: switch ((isPhone, isPassword)) {
          (true, _) => TextInputType.phone,
          (_, true) => TextInputType.visiblePassword,
          _ => autofillHints?.contains(AutofillHints.name) ?? false
              ? TextInputType.name
              : TextInputType.emailAddress,
        },
        inputFormatters: [if (isPhone) FilteringTextInputFormatter.digitsOnly],
        isPassword: isPassword,
        hasError: error != null,
        autofillHints: autofillHints,
        onChanged: onChanged,
        onSubmitted: onSubmitted,
      ),
    );
  }
}

/// Strength bar that follows the password being typed.
class AuthPasswordStrength extends StatelessWidget {
  final TextEditingController controller;

  const AuthPasswordStrength(this.controller, {super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: controller,
        builder: (_, value, _) => NinePasswordStrengthBar(password: value.text),
      );
}
