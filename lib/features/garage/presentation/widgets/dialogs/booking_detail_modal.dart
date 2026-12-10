import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../../core/router/route_names.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/currency_formatter.dart';
import '../../../domain/entities/booking_entity.dart';

/// Pure presentation status label & tone helper shared by Garage screens & modals.
class GarageStatusHelper {
  GarageStatusHelper._();

  static String label(String rawStatus) {
    return switch (rawStatus.toLowerCase()) {
      'confirmed' => 'Dikonfirmasi',
      'checked_in' => 'Check-In',
      'in_progress' => 'Dikerjakan',
      'completed' || 'done' => 'Selesai',
      'cancelled' => 'Dibatalkan',
      _ => 'Menunggu',
    };
  }

  static NineTone tone(String rawStatus) {
    return switch (rawStatus.toLowerCase()) {
      'confirmed' || 'checked_in' || 'in_progress' => NineTone.info,
      'completed' || 'done' => NineTone.success,
      'cancelled' => NineTone.danger,
      _ => NineTone.warning,
    };
  }
}

/// Modal detail booking & E-SPK built on `NineInfoDetailSheet`.
class BookingDetailModal {
  BookingDetailModal._();

  static Future<void> show(BuildContext context, BookingEntity booking) {
    final ticket = booking.bookingTicket ?? 'DRAFT-SPK';
    final serviceSummary = booking.itemNames.isNotEmpty
        ? booking.itemNames.join(', ')
        : 'Reservasi Servis Bengkel';

    return NineInfoDetailSheet.show(
      context,
      data: NineInfoDetailData(
        title: serviceSummary,
        subtitle: '#$ticket',
        headerIcon: TablerIcons.file_certificate,
        headerIconBg: AppColors.primaryTint,
        headerIconColor: AppColors.primaryDark,
        statusLabel: GarageStatusHelper.label(booking.status),
        statusTone: GarageStatusHelper.tone(booking.status),
        rows: [
          NineInfoDetailRow(label: 'Nomor Tiket SPK', value: ticket, isBold: true),
          NineInfoDetailRow(
            label: 'Cabang Bengkel',
            value: booking.workshopName?.isNotEmpty == true
                ? booking.workshopName!
                : 'Nine Garage Resmi',
          ),
          NineInfoDetailRow(
            label: 'Jadwal Kedatangan',
            value: '${booking.bookingDate} • ${booking.hour} WIB',
          ),
          NineInfoDetailRow(
            label: 'Kendaraan',
            value: '${booking.vehicleModel} (${booking.vehiclePlat})',
          ),
          NineInfoDetailRow(label: 'Pelanggan', value: booking.customerName),
          if (booking.discountAmount > 0)
            NineInfoDetailRow(
              label: 'Diskon Voucher',
              value: '- ${CurrencyFormatter.format(booking.discountAmount)}',
              valueColor: AppColors.successText,
            ),
          NineInfoDetailRow(
            label: 'Total Estimasi',
            value: CurrencyFormatter.format(booking.totalAmount),
            valueColor: AppColors.successText,
            isBold: true,
          ),
        ],
        primaryActionLabel: 'Salin Nomor Tiket',
        onPrimaryAction: () {
          unawaited(HapticFeedback.lightImpact());
          unawaited(Clipboard.setData(ClipboardData(text: ticket)));
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Nomor tiket $ticket disalin ke clipboard')),
          );
        },
        secondaryActionLabel:
            booking.bookingTicket != null ? 'Ubah Jadwal Reservasi' : null,
        onSecondaryAction: booking.bookingTicket != null
            ? () {
                unawaited(HapticFeedback.lightImpact());
                Navigator.of(context).pop();
                unawaited(
                  GoRouter.maybeOf(context)?.push(
                    RouteNames.booking,
                    extra: booking.bookingTicket,
                  ),
                );
              }
            : null,
      ),
    );
  }
}
