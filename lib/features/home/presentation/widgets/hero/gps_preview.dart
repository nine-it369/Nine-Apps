import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:nine_ui_app/nine_ui.dart';
import '../../../../../core/router/route_names.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../shared/widgets/hero/hero_hud.dart';
import '../../../../../shared/widgets/map/osm_map_preview.dart';
import '../../../domain/entities/home_cockpit_entity.dart';
import '../../blocs/home_bloc.dart';
import '../../blocs/home_event.dart';
import '../../utils/home_formatters.dart';

/// Vehicle position on an OpenStreetMap picture.
class GpsPreview extends StatelessWidget {
  final HomeGpsSnapshotEntity gps;
  final HomeVehicleEntity? vehicle;
  final bool isRefreshing;

  const GpsPreview({super.key, required this.gps, this.vehicle, this.isRefreshing = false});

  Future<void> _copyLink(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    unawaited(HapticFeedback.lightImpact());
    await Clipboard.setData(
      ClipboardData(text: '${OsmMapPreview.link(gps.latitude, gps.longitude)}'),
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Tautan lokasi disalin. Tempel untuk membagikan.')));
  }

  @override
  Widget build(BuildContext context) {
    final vehicle = this.vehicle;
    return HeroStage(
      background: OsmMapPreview(
        latitude: gps.latitude,
        longitude: gps.longitude,
        // Middle of the part that the pills and the panel leave free.
        focus: const Alignment(0, -0.08),
        marker: NineRadarPulsePin(
          size: 62,
          animate: false,
          icon: Icon(
            vehicle?.category == HomeVehicleCategory.motorcycle
                ? TablerIcons.motorbike
                : TablerIcons.car,
            size: 18,
            color: AppColors.primary,
          ),
        ),
      ),
      leading: const OsmAttribution(),
      actions: [
        HeroHudButton(
          icon: TablerIcons.share,
          tooltip: 'Bagikan lokasi',
          onTap: () => unawaited(_copyLink(context)),
        ),
        HeroHudButton(
          icon: TablerIcons.refresh,
          tooltip: 'Perbarui lokasi',
          isBusy: isRefreshing,
          onTap: () {
            unawaited(HapticFeedback.lightImpact());
            context.read<HomeBloc>().add(const RefreshHomeGpsEvent());
          },
        ),
      ],
      panel: HeroPanel(
        icon: TablerIcons.map_pin,
        title: gps.address,
        subtitle: [
          ?vehicle?.plateNumber,
          HomeFormatters.formatRelativeUpdate(gps.lastUpdatedAt),
        ].join(' • '),
        status: gps.isParked ? 'Parkir' : '${gps.speedKmh} km/j',
        onTap: () => unawaited(GoRouter.maybeOf(context)?.push(RouteNames.iotGps)),
      ),
    );
  }
}
