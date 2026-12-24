import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../core/router/route_names.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/media/nine_art.dart';
import '../../../../shared/widgets/forms/nine_form_widgets.dart';
import '../../../auth/domain/entities/whatsapp_verification.dart';
import '../../../auth/presentation/widgets/auth_feedback.dart';
import '../blocs/spk_list_bloc.dart';
import '../blocs/spk_list_event.dart';
import '../blocs/spk_list_state.dart';
import '../widgets/booking_summary_card.dart';
import '../../../../shared/widgets/controls/filter_pill.dart';
import '../../../../shared/widgets/layout/centered_message.dart';
import '../../../../shared/widgets/layout/message_card.dart';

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
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: BlocConsumer<SpkListBloc, SpkListState>(
          listenWhen: (previous, current) =>
              current.status == SpkListStatus.loaded &&
              current.errorMessage != null &&
              current.errorMessage != previous.errorMessage,
          listener: (context, state) => ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.errorMessage!))),
          builder: (context, state) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NineSubScreenHeader(
                  title: 'Riwayat Booking & SPK',
                  subtitle: 'Daftar pemesanan pengerjaan bengkel resmi',
                  onBack: () => _closeScreen(context),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      NineSquareIconButton(
                        icon: TablerIcons.qrcode,
                        tooltip: 'Lacak nomor tiket SPK',
                        onPressed: () => _push(context, RouteNames.ticketLookup),
                      ),
                      const SizedBox(width: 8),
                      NineSquareIconButton(
                        icon: TablerIcons.plus,
                        tooltip: 'Buat booking baru',
                        filled: true,
                        onPressed: () => _push(context, RouteNames.booking),
                      ),
                    ],
                  ),
                ),
                _SpkFilterBar(
                  selected: state.selectedFilter,
                  onSelect: (filter) {
                    context.read<SpkListBloc>().add(SelectSpkFilterEvent(filter));
                  },
                ),
                const SizedBox(height: AppSpacing.space2),
                Expanded(
                  child: _SpkListBody(
                    state: state,
                    onRetry: () {
                      if (context.mounted) {
                        context.read<SpkListBloc>().add(const LoadSpkListEvent());
                      }
                    },
                    onNewBooking: () => _push(context, RouteNames.booking),
                    onLookupTicket: () => _push(context, RouteNames.ticketLookup),
                    onLoadMore: () =>
                        context.read<SpkListBloc>().add(const LoadMoreSpkListEvent()),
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
    (SpkStatusFilter.cancelled, 'Dibatalkan'),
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
            FilterPill(
              label: _items[i].$2,
              selected: selected == _items[i].$1,
              onTap: () => onSelect(_items[i].$1),
            ),
          ],
        ],
      ),
    );
  }
}

class _SpkListBody extends StatelessWidget {
  final SpkListState state;
  final VoidCallback onRetry;
  final VoidCallback onNewBooking;
  final VoidCallback onLookupTicket;
  final VoidCallback onLoadMore;

  const _SpkListBody({
    required this.state,
    required this.onRetry,
    required this.onNewBooking,
    required this.onLookupTicket,
    required this.onLoadMore,
  });

  @override
  Widget build(BuildContext context) {
    if (state.status == SpkListStatus.loading) {
      return const NineScreenLoading(message: 'Memuat riwayat booking & SPK...');
    }
    if (state.status == SpkListStatus.error) {
      return CenteredMessage(
        child: NineMessageCard.error(
          title: 'Riwayat SPK Belum Tersedia',
          message: state.errorMessage ?? 'Gagal memuat daftar reservasi Anda.',
          onRetry: onRetry,
        ),
      );
    }

    if (state.status == SpkListStatus.signedOut) {
      return CenteredMessage(
        child: NineMessageCard(
          art: NineArt.profile,
          title: 'Masuk untuk Melihat Riwayat',
          message: 'Booking dan SPK tersimpan di akun Nine Anda. Punya nomor tiket? Lacak tanpa masuk.',
          actionLabel: 'Masuk',
          onAction: () async {
            await openAuthScreen(context, channel: AuthChannel.garage);
            onRetry();
          },
          secondaryLabel: 'Lacak Nomor Tiket SPK',
          onSecondary: onLookupTicket,
        ),
      );
    }

    final bookings = state.filteredBookings;
    if (bookings.isEmpty) {
      return CenteredMessage(
        child: NineMessageCard(
          art: NineArt.spk,
          title: 'Belum Ada Riwayat SPK',
          message: 'Buat reservasi bengkel baru atau lacak nomor tiket SPK Anda secara langsung.',
          actionLabel: 'Buat Booking Baru',
          onAction: onNewBooking,
          secondaryLabel: 'Lacak Nomor Tiket SPK',
          onSecondary: onLookupTicket,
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
      itemCount: bookings.length + (state.hasMore ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.space3),
      itemBuilder: (context, index) => index < bookings.length
          ? BookingSummaryCard(booking: bookings[index])
          : NineButton.secondary(
              text: 'Muat Riwayat Sebelumnya',
              block: true,
              loading: state.isLoadingMore,
              onPressed: onLoadMore,
            ),
    );
  }
}

