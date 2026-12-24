import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../home/presentation/widgets/home_coming_soon_state.dart';

/// Frame shared by the profile sub screens: header above a scrolling column.
class AccountSubScreen extends StatelessWidget {
  final String title;
  final String subtitle;
  final Widget? trailing;
  final List<Widget> children;

  /// Replaces [children] with an honest "Segera Hadir" message.
  final String? comingSoon;

  const AccountSubScreen({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.children = const [],
    this.comingSoon,
  });

  @override
  Widget build(BuildContext context) {
    final message = comingSoon;
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: Column(
          children: [
            NineSubScreenHeader(
              title: title,
              subtitle: subtitle,
              trailing: trailing,
              onBack: () => unawaited(Navigator.of(context).maybePop()),
            ),
            Expanded(
              child: message != null
                  ? HomeComingSoonState(message: message)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                      children: children,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Uppercase 11px heading above a group of cards.
class AccountSectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const AccountSectionTitle(this.title, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title.toUpperCase(),
              style: AppTextStyles.tabularSmall.copyWith(
                color: AppColors.textSecondary,
                letterSpacing: 0.6,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Replaces any visible snackbar with [message].
void showAccountMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des', //
];

/// "04 Nov 2026", or "04 Nov" without the year.
String formatAccountDate(DateTime date, {bool withYear = true}) {
  final day = '${date.day.toString().padLeft(2, '0')} ${_months[date.month - 1]}';
  return withYear ? '$day ${date.year}' : day;
}
