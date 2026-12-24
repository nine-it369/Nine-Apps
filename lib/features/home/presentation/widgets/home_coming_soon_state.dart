import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../../shared/widgets/layout/centered_message.dart';
import '../../../../shared/widgets/layout/message_card.dart';

/// Honest placeholder for Home features whose backend is not deployed yet
/// (staging/prod). Replaces demo data so customers never see fake records.
class HomeComingSoonState extends StatelessWidget {
  final String message;
  final VoidCallback? onBack;

  const HomeComingSoonState({super.key, required this.message, this.onBack});

  @override
  Widget build(BuildContext context) {
    return CenteredMessage(
      child: NineMessageCard(
        icon: TablerIcons.rocket,
        title: 'Segera Hadir',
        message: message,
        actionLabel: 'Kembali',
        onAction: onBack,
      ),
    );
  }
}
