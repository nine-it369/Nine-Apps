import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/widgets/layout/centered_message.dart';

/// Honest placeholder for Home features whose backend is not deployed yet
/// (staging/prod). Replaces demo data so customers never see fake records.
class HomeComingSoonState extends StatelessWidget {
  final String message;
  final VoidCallback? onBack;

  const HomeComingSoonState({super.key, required this.message, this.onBack});

  @override
  Widget build(BuildContext context) {
    return CenteredMessage(
      child: NineEmptyState(
        icon: const Icon(TablerIcons.rocket, size: 40, color: AppColors.primary),
        title: 'Segera Hadir',
        description: message,
        action: onBack == null
            ? null
            : NineButton.secondary(text: 'Kembali', onPressed: onBack),
      ),
    );
  }
}
