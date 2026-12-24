import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../bento/bento_card.dart';
import '../media/nine_art.dart';
import '../forms/nine_form_widgets.dart';

/// Centered message in a card, for empty and failed content.
class NineMessageCard extends StatelessWidget {
  final IconData? icon;

  /// Picture in place of the [icon].
  final NineArt? art;
  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  const NineMessageCard({
    super.key,
    this.icon,
    this.art,
    required this.title,
    required this.message,
    this.actionLabel = 'Coba Lagi',
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
  }) : assert(icon != null || art != null, 'Give an icon or a picture');

  /// Content that failed to load, with a retry button.
  const NineMessageCard.error({
    super.key,
    required this.title,
    required this.message,
    required VoidCallback onRetry,
    String retryLabel = 'Coba Lagi',
  })  : icon = TablerIcons.cloud_off,
        art = null,
        actionLabel = retryLabel,
        onAction = onRetry,
        secondaryLabel = null,
        onSecondary = null;

  @override
  Widget build(BuildContext context) {
    return BentoCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: art != null
                ? NineArtImage(art!, size: 84)
                : Container(
                    width: 60,
                    height: 60,
                    decoration: const BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, size: 28, color: AppColors.limeText),
                  ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.labelMedium.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          if (onAction != null) ...[
            const SizedBox(height: 16),
            NinePillButton(label: actionLabel, height: 44, onPressed: onAction),
          ],
          if (secondaryLabel case final label?) ...[
            const SizedBox(height: 8),
            NinePillButton(label: label, height: 44, secondary: true, onPressed: onSecondary),
          ],
        ],
      ),
    );
  }
}
