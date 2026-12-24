import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../shared/widgets/media/nine_art.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../domain/entities/booking_entity.dart';
import 'dialogs/booking_detail_modal.dart';

/// Booking ticket card used on the landing screen and in the SPK history.
class BookingSummaryCard extends StatelessWidget {
  final BookingEntity booking;

  const BookingSummaryCard({super.key, required this.booking});

  @override
  Widget build(BuildContext context) {
    final status = booking.bookingStatus;
    final vehicle = '${booking.vehicleModel} (${booking.vehiclePlat})';
    final muted = AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary);
    return BentoCard(
      onTap: () => unawaited(BookingDetailModal.show(context, booking)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '#${booking.bookingTicket ?? ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono
                      .copyWith(fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
              ),
              const SizedBox(width: 8),
              NineStatusPill(
                label: GarageStatusHelper.label(status),
                tone: GarageStatusHelper.tone(status),
                surface: NineStatusSurface.soft,
                borderless: true,
              ),
              const SizedBox(width: 4),
              const Icon(TablerIcons.chevron_right, size: 14, color: AppColors.ink),
            ],
          ),
          const Divider(height: 18, color: AppColors.borderSubtle),
          Text(
            booking.itemNames.isEmpty ? vehicle : booking.itemNames.join(', '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.tabularMedium,
          ),
          const SizedBox(height: 2),
          Text(
            '${DateTimeUtils.apiDateLabel(booking.bookingDate)} • ${booking.hour} WIB',
            style: muted,
          ),
          const Divider(height: 20, color: AppColors.borderSubtle),
          Row(
            children: [
              const NineArtImage(NineArt.address, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  booking.workshopName ?? 'Nine Garage',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: muted,
                ),
              ),
              const SizedBox(width: 8),
              const NineArtImage(NineArt.car, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  vehicle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: muted,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
