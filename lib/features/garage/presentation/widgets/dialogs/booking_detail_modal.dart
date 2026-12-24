import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../../core/utils/date_time_utils.dart';
import '../../../../../core/router/route_names.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../core/utils/currency_formatter.dart';
import '../../../domain/entities/booking_entity.dart';
import '../../../domain/entities/booking_status.dart';
import '../../blocs/booking_detail_bloc.dart';

/// Presentation label & tone for the domain [BookingStatus] (exhaustive).
class GarageStatusHelper {
  GarageStatusHelper._();

  static String label(BookingStatus status) => switch (status) {
        BookingStatus.pending => 'Menunggu',
        BookingStatus.confirmed => 'Dikonfirmasi',
        BookingStatus.inProgress => 'Dikerjakan',
        BookingStatus.completed => 'Selesai',
        BookingStatus.cancelled => 'Dibatalkan',
        BookingStatus.noShow => 'Tidak Hadir',
        BookingStatus.unknown => 'Diproses',
      };

  static NineTone tone(BookingStatus status) => switch (status) {
        BookingStatus.pending => NineTone.warning,
        BookingStatus.confirmed || BookingStatus.inProgress => NineTone.info,
        BookingStatus.completed => NineTone.success,
        BookingStatus.cancelled || BookingStatus.noShow => NineTone.danger,
        BookingStatus.unknown => NineTone.neutral,
      };
}

/// Booking & E-SPK detail sheet. Shows the history item immediately and swaps
/// in the full detail from `GET /customers/me/bookings/:ticket`.
/// Requires a [BookingDetailBloc] above the given `context`.
class BookingDetailModal {
  BookingDetailModal._();

  static Future<void> show(BuildContext context, BookingEntity summary) {
    final bloc = context.read<BookingDetailBloc>()..add(LoadBookingDetailEvent(summary));
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.nineTheme.cardBackground,
      barrierColor: AppColors.scrim,
      shape: const RoundedRectangleBorder(borderRadius: NineRadii.roundedSheetTop),
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: BlocBuilder<BookingDetailBloc, BookingDetailState>(
          builder: (sheetContext, state) => NineInfoDetailSheet(
            data: _toData(context, state.booking ?? summary, state),
          ),
        ),
      ),
    );
  }

  static NineInfoDetailData _toData(
    BuildContext hostContext,
    BookingEntity booking,
    BookingDetailState state,
  ) {
    final ticket = booking.bookingTicket ?? '';
    final status = booking.bookingStatus;
    final workshop = booking.workshopName ?? '';
    final description = switch (state.status) {
      BookingDetailStatus.loading => 'Memuat rincian layanan…',
      BookingDetailStatus.error => state.errorMessage,
      _ => null,
    };

    return NineInfoDetailData(
      title: booking.itemNames.isNotEmpty ? booking.itemNames.first : 'Reservasi Nine Garage',
      subtitle: ticket.isNotEmpty ? '#$ticket' : null,
      description: description,
      headerIcon: TablerIcons.file_certificate,
      headerIconBg: AppColors.primaryTint,
      headerIconColor: AppColors.primaryDark,
      statusLabel: GarageStatusHelper.label(status),
      statusTone: GarageStatusHelper.tone(status),
      rows: [
        if (ticket.isNotEmpty)
          NineInfoDetailRow(label: 'Nomor Tiket SPK', value: ticket, isBold: true),
        if (workshop.isNotEmpty) NineInfoDetailRow(label: 'Cabang Bengkel', value: workshop),
        NineInfoDetailRow(
          label: 'Jadwal Kedatangan',
          value: '${DateTimeUtils.apiDateLabel(booking.bookingDate)} • ${booking.hour} WIB',
        ),
        NineInfoDetailRow(
          label: 'Kendaraan',
          value: '${booking.vehicleModel} (${booking.vehiclePlat})',
        ),
        if (booking.itemNames.isNotEmpty)
          NineInfoDetailRow(label: 'Layanan & Produk', value: booking.itemNames.join(', ')),
        if (booking.customerName.isNotEmpty)
          NineInfoDetailRow(label: 'Pelanggan', value: booking.customerName),
        if (booking.subTotal > 0)
          NineInfoDetailRow(label: 'Subtotal', value: CurrencyFormatter.format(booking.subTotal)),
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
      primaryActionLabel: ticket.isNotEmpty ? 'Salin Nomor Tiket' : null,
      onPrimaryAction: ticket.isEmpty ? null : () => _copyTicket(hostContext, ticket),
      secondaryActionLabel: status.isReschedulable ? 'Ubah Jadwal' : null,
      onSecondaryAction:
          status.isReschedulable ? () => _reschedule(hostContext, ticket) : null,
    );
  }

  static void _copyTicket(BuildContext context, String ticket) {
    unawaited(HapticFeedback.lightImpact());
    unawaited(Clipboard.setData(ClipboardData(text: ticket)));
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Nomor tiket $ticket disalin ke clipboard')),
    );
  }

  static void _reschedule(BuildContext context, String ticket) {
    unawaited(HapticFeedback.lightImpact());
    Navigator.of(context).pop();
    unawaited(GoRouter.maybeOf(context)?.push(RouteNames.booking, extra: ticket));
  }
}
