import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../core/utils/date_time_utils.dart';
import '../../../../shared/widgets/media/nine_art.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../shared/widgets/bento/bento_card.dart';
import '../../../../shared/widgets/buttons/nine_primary_button.dart';
import '../../../../shared/widgets/buttons/nine_secondary_button.dart';
import '../../../../shared/widgets/layout/pop_in.dart';
import '../../domain/entities/booking_entity.dart';
import '../../domain/entities/booking_status.dart';
import '../widgets/dialogs/booking_detail_modal.dart';

class BookingSuccessScreen extends StatelessWidget {
  final BookingEntity? booking;

  const BookingSuccessScreen({super.key, this.booking});

  @override
  Widget build(BuildContext context) {
    final ticket = booking?.bookingTicket ?? '-';
    final status = booking?.bookingStatus ?? BookingStatus.pending;

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text('Konfirmasi Booking', style: AppTextStyles.h3),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        child: Column(
          children: [
            const PopIn(child: NineArtImage(NineArt.booking, size: 104)),
            const SizedBox(height: 16),
            Text(
              'Reservasi Servis Berhasil!',
              style: AppTextStyles.h2,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Digital Work Order (SPK) Anda telah tercatat di sistem bengkel Nine Garage.',
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),

            BentoCard(
              backgroundColor: AppColors.obsidian,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Digital Work Order',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.mono.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      NineStatusPill(
                        label: GarageStatusHelper.label(status),
                        tone: GarageStatusHelper.tone(status),
                        surface: NineStatusSurface.soft,
                        borderless: true,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.textInverse,
                      borderRadius: AppRadius.squircleRadius,
                    ),
                    child: QrImageView(
                      data: ticket,
                      version: QrVersions.auto,
                      size: 140,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: AppColors.obsidian,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: AppColors.obsidian,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    ticket,
                    style: AppTextStyles.monoLarge.copyWith(
                      color: AppColors.textInverse,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tunjukkan QR Code ini saat check-in di resepsionis bengkel',
                    style: AppTextStyles.bodySmall.copyWith(color: AppColors.textInverse.withValues(alpha: 0.6)),
                    textAlign: TextAlign.center,
                  ),
                  Divider(height: 24, color: AppColors.textInverse.withValues(alpha: 0.24)),
                  _buildTicketRow('Pelanggan', booking?.customerName ?? '-'),
                  _buildTicketRow('WhatsApp', booking?.customerPhone ?? '-'),
                  _buildTicketRow(
                    'Kendaraan',
                    '${booking?.vehicleModel ?? "-"} (${booking?.vehiclePlat ?? "-"})',
                  ),
                  _buildTicketRow(
                    'Jadwal',
                    '${DateTimeUtils.apiDateLabel(booking?.bookingDate ?? '-')}, ${booking?.hour ?? '-'} WIB',
                  ),
                  if (booking?.workshopName case final workshop?)
                    _buildTicketRow('Cabang', workshop),
                  if (booking != null && booking!.itemNames.isNotEmpty)
                    _buildTicketRow('Layanan', booking!.itemNames.join(', ')),
                  _buildTicketRow(
                    'Total Estimasi',
                    CurrencyFormatter.format(booking?.totalAmount ?? 0),
                    isHighlighted: true,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            NinePrimaryButton(
              label: 'Kembali ke Beranda Garage',
              icon: Icons.home_rounded,
              onPressed: () => context.go(RouteNames.garage),
            ),
            const SizedBox(height: 12),
            NineSecondaryButton(
              label: 'Cek Tiket SPK Lainnya',
              icon: Icons.qr_code_scanner_rounded,
              onPressed: () => context.pushReplacement(RouteNames.ticketLookup, extra: ticket),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTicketRow(String label, String value, {bool isHighlighted = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.bodySmall.copyWith(color: AppColors.textInverse.withValues(alpha: 0.7))),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              style: AppTextStyles.bodyMedium.copyWith(
                color: isHighlighted ? AppColors.primary : AppColors.textInverse,
                fontWeight: isHighlighted ? FontWeight.w700 : FontWeight.w600,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
