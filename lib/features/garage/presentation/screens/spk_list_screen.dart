import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/entities/booking_entity.dart';
import '../blocs/spk_list_bloc.dart';
import '../blocs/spk_list_event.dart';
import '../blocs/spk_list_state.dart';
import '../widgets/dialogs/booking_detail_modal.dart';

/// SCR-07: Daftar Riwayat Booking & Digital SPK (`screen-garage-spk`).
class SpkListScreen extends StatelessWidget {
  const SpkListScreen({super.key});

  void _closeScreen(BuildContext context) {
    unawaited(HapticFeedback.lightImpact());
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else {
      unawaited(Navigator.of(context).maybePop());
    }
  }

  void _push(BuildContext context, String route) {
    unawaited(HapticFeedback.lightImpact());
    unawaited(GoRouter.maybeOf(context)?.push(route));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: SafeArea(
        child: BlocBuilder<SpkListBloc, SpkListState>(
          builder: (context, state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenGutter,
                    AppSpacing.space2,
                    AppSpacing.screenGutter,
                    AppSpacing.space2,
                  ),
                  child: NinePageHeader(
                    title: 'Riwayat Booking & SPK',
                    subtitle: 'Daftar reservasi bengkel resmi Nine',
                    onBackPressed: () => _closeScreen(context),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        NineButton.secondary(
                          iconOnly: true,
                          size: NineSize.sm,
                          icon: const Icon(TablerIcons.qrcode, size: 18),
                          onPressed: () => _push(context, RouteNames.ticketLookup),
                        ),
                        const SizedBox(width: AppSpacing.space2),
                        NineButton.obsidian(
                          iconOnly: true,
                          size: NineSize.sm,
                          icon: const Icon(
                            TablerIcons.plus,
                            size: 18,
                            color: AppColors.primary,
                          ),
                          onPressed: () => _push(context, RouteNames.booking),
                        ),
                      ],
                    ),
                  ),
                ),
                _SpkFilterBar(
                  selected: state.selectedFilter,
                  onSelect: (filter) {
                    unawaited(HapticFeedback.lightImpact());
                    context.read<SpkListBloc>().add(SelectSpkFilterEvent(filter));
                  },
                ),
                const SizedBox(height: AppSpacing.space2),
                Expanded(
                  child: _SpkListBody(
                    state: state,
                    onRetry: () =>
                        context.read<SpkListBloc>().add(const LoadSpkListEvent()),
                    onNewBooking: () => _push(context, RouteNames.booking),
                    onLookupTicket: () => _push(context, RouteNames.ticketLookup),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SpkFilterBar extends StatelessWidget {
  final SpkStatusFilter selected;
  final ValueChanged<SpkStatusFilter> onSelect;

  const _SpkFilterBar({required this.selected, required this.onSelect});

  static const List<(SpkStatusFilter filter, String label)> _items = [
    (SpkStatusFilter.all, 'Semua'),
    (SpkStatusFilter.pending, 'Menunggu'),
    (SpkStatusFilter.confirmed, 'Dikonfirmasi'),
    (SpkStatusFilter.completed, 'Selesai'),
  ];

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.screenGutter,
        vertical: AppSpacing.space1,
      ),
      child: Row(
        children: [
          for (var i = 0; i < _items.length; i++) ...[
            if (i > 0) const SizedBox(width: AppSpacing.space2),
            _FilterPill(
              label: _items[i].$2,
              isSelected: selected == _items[i].$1,
              onTap: () => onSelect(_items[i].$1),
            ),
          ],
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return NineSpringTap(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.obsidian : AppColors.surfaceSubtle,
          borderRadius: AppRadius.pillRadius,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTextStyles.labelMedium.copyWith(
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? AppColors.textInverse : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SpkListBody extends StatelessWidget {
  final SpkListState state;
  final VoidCallback onRetry;
  final VoidCallback onNewBooking;
  final VoidCallback onLookupTicket;

  const _SpkListBody({
    required this.state,
    required this.onRetry,
    required this.onNewBooking,
    required this.onLookupTicket,
  });

  @override
  Widget build(BuildContext context) {
    if (state.status == SpkListStatus.loading) {
      return const NineScreenLoading(message: 'Memuat riwayat booking & SPK...');
    }
    if (state.status == SpkListStatus.error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space6),
          child: NineErrorState(
            title: 'Riwayat SPK Belum Tersedia',
            message: state.errorMessage ?? 'Gagal memuat daftar reservasi Anda.',
            onRetry: onRetry,
          ),
        ),
      );
    }

    final bookings = state.filteredBookings;
    if (bookings.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.space6),
          child: NineEmptyState(
            icon: const Icon(TablerIcons.file_certificate),
            title: 'Belum Ada Riwayat SPK',
            description:
                'Buat reservasi bengkel baru atau lacak nomor tiket SPK Anda secara langsung.',
            action: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                NineButton.obsidian(
                  text: 'Buat Booking Baru',
                  block: true,
                  leadingIcon: const Icon(
                    TablerIcons.calendar_plus,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  onPressed: onNewBooking,
                ),
                const SizedBox(height: AppSpacing.space2),
                NineButton.secondary(
                  text: 'Lacak Nomor Tiket SPK',
                  block: true,
                  leadingIcon: const Icon(TablerIcons.qrcode, size: 16),
                  onPressed: onLookupTicket,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenGutter,
        AppSpacing.space2,
        AppSpacing.screenGutter,
        AppSpacing.space8,
      ),
      itemCount: bookings.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.space3),
      itemBuilder: (context, index) => _SpkBookingCard(booking: bookings[index]),
    );
  }
}

class _SpkBookingCard extends StatelessWidget {
  final BookingEntity booking;

  const _SpkBookingCard({required this.booking});

  @override
  Widget build(BuildContext context) {
    final ticket = booking.bookingTicket ?? 'DRAFT-SPK';
    final title = booking.itemNames.isNotEmpty
        ? booking.itemNames.join(', ')
        : 'Servis Bengkel Nine Garage';

    return NineCard(
      interactive: true,
      onTap: () => unawaited(BookingDetailModal.show(context, booking)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '#$ticket',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.mono.copyWith(color: AppColors.textPrimary),
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: NineStatusPill(
                  label: GarageStatusHelper.label(booking.status),
                  tone: GarageStatusHelper.tone(booking.status),
                  surface: NineStatusSurface.soft,
                  borderless: true,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.space2),
          const Divider(height: 1, color: AppColors.borderSubtle),
          const SizedBox(height: AppSpacing.space2),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.labelLarge,
          ),
          const SizedBox(height: 4),
          Text(
            '${booking.bookingDate} • ${booking.hour} WIB',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: AppSpacing.space3),
          const Divider(height: 1, color: AppColors.borderSubtle),
          const SizedBox(height: AppSpacing.space2),
          Row(
            children: [
              const Icon(TablerIcons.map_pin, size: 14, color: AppColors.successText),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  booking.workshopName?.isNotEmpty == true
                      ? booking.workshopName!
                      : 'Cabang Resmi Nine',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(width: AppSpacing.space2),
              Text(
                CurrencyFormatter.format(booking.totalAmount),
                style: AppTextStyles.tabularSmall.copyWith(color: AppColors.successText),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
