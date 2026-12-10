import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../blocs/auth_bloc.dart';
import '../blocs/auth_event.dart';
import '../blocs/auth_state.dart';

/// Shared building blocks for the Login, Register and Forgot Password screens.

void showAuthSnackBar(BuildContext context, String message, {bool success = false}) {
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
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(backgroundColor: AppColors.dangerText, content: Text(error)),
    );
  } else if (info != null) {
    showAuthSnackBar(context, info);
  }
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
  final String title;
  final String subtitle;
  final Widget? trailing;
  final Widget child;

  const AuthScaffold({
    super.key,
    required this.title,
    required this.subtitle,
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
              NinePageHeader(
                title: title,
                subtitle: subtitle,
                onBackPressed: () => closeAuthScreen(context),
                trailing: trailing,
              ),
              const SizedBox(height: AppSpacing.space4),
              NineCard(
                radius: NineCardRadius.bento,
                padding: NineCardPadding.lg,
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AuthCardHeading extends StatelessWidget {
  final String title;
  final String subtitle;

  const AuthCardHeading({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title, textAlign: TextAlign.center, style: AppTextStyles.h2.copyWith(fontSize: 18)),
        const SizedBox(height: AppSpacing.space1),
        Text(
          subtitle,
          textAlign: TextAlign.center,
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
          style: AppTextStyles.bodySmall.copyWith(fontSize: 12, color: AppColors.textSecondary),
        ),
        GestureDetector(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Text(
              action,
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w800,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
