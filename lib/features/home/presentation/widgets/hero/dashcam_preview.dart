import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/router/route_names.dart';
import '../../../../../core/theme/app_colors.dart';
import '../../../../../shared/widgets/hero/hero_hud.dart';
import '../../../domain/entities/home_cockpit_entity.dart';
import '../../blocs/home_bloc.dart';
import '../../blocs/home_event.dart';
import '../../utils/home_formatters.dart';

/// Camera picture with the recording state and the space left on the card.
class DashcamPreview extends StatelessWidget {
  final HomeDashcamSnapshotEntity dashcam;

  const DashcamPreview({super.key, required this.dashcam});

  @override
  Widget build(BuildContext context) {
    void send(HomeEvent event) {
      unawaited(HapticFeedback.lightImpact());
      context.read<HomeBloc>().add(event);
    }

    final camera = dashcam.isRearCamera ? 'Kamera Belakang' : 'Kamera Depan';
    return HeroStage(
      background: Image.asset(
        'assets/images/dashcam_car_stream.jpg',
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const ColoredBox(color: AppColors.obsidian),
      ),
      leading: HeroBadge(
        dashcam.isStreaming ? 'Live' : 'Dijeda',
        dotColor: dashcam.isStreaming ? AppColors.danger : AppColors.brandLightGrey,
      ),
      actions: [
        HeroHudButton(
          icon: dashcam.isStreaming ? TablerIcons.player_pause : TablerIcons.player_play,
          tooltip: dashcam.isStreaming ? 'Jeda' : 'Putar',
          onTap: () => send(const ToggleDashcamStreamEvent()),
        ),
        HeroHudButton(
          icon: TablerIcons.camera_rotate,
          tooltip: 'Ganti Kamera',
          onTap: () => send(const ToggleDashcamCameraEvent()),
        ),
      ],
      panel: HeroPanel(
        icon: TablerIcons.camera,
        title: camera,
        subtitle:
            'MicroSD ${HomeFormatters.formatStorage(dashcam.storageUsedGb, dashcam.storageTotalGb)}',
        status: dashcam.resolutionLabel,
        progress: dashcam.storageRatio,
        onTap: () => GoRouter.maybeOf(context)?.go(RouteNames.accessories),
      ),
    );
  }
}
