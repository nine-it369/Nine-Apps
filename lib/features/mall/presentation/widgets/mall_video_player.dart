import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:video_player/video_player.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_radius.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/entities/mall_entities.dart';
import '../../../../shared/widgets/media/nine_network_image.dart';

/// The backend stores no video covers; the known showcase videos have a bundled one.
String mallVideoPoster(MallVideoEntity video) {
  if (video.posterUrl.isNotEmpty) return video.posterUrl;
  final title = video.title.toLowerCase();
  if (title.contains('carpet') || title.contains('karpet')) return 'assets/mall/poster_karpet.webp';
  if (title.contains('shooting') || title.contains('tembak')) return 'assets/mall/poster_tembak.webp';
  if (title.contains('biled')) return 'assets/mall/poster_biled.webp';
  return '';
}

Future<void> showMallVideo(BuildContext context, MallVideoEntity video) => showDialog<void>(
      context: context,
      barrierColor: AppColors.scrim,
      builder: (_) => _MallVideoDialog(video: video),
    );

class _MallVideoDialog extends StatefulWidget {
  final MallVideoEntity video;

  const _MallVideoDialog({required this.video});

  @override
  State<_MallVideoDialog> createState() => _MallVideoDialogState();
}

class _MallVideoDialogState extends State<_MallVideoDialog> {
  VideoPlayerController? _controller;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_start());
  }

  Future<void> _start() async {
    final url = widget.video.videoUrl;
    if (url.isEmpty) {
      setState(() => _failed = true);
      return;
    }
    final controller = url.startsWith('assets/')
        ? VideoPlayerController.asset(url)
        : VideoPlayerController.networkUrl(Uri.parse(url));
    _controller = controller;
    try {
      await controller.initialize();
      if (!mounted) return;
      setState(() {});
      await controller.play();
    } on Object {
      // Unsupported format, no connection or no player on this platform.
      if (mounted) setState(() => _failed = true);
    }
  }

  @override
  void dispose() {
    unawaited(_controller?.dispose());
    super.dispose();
  }

  void _togglePlay(VideoPlayerController controller) {
    unawaited(controller.value.isPlaying ? controller.pause() : controller.play());
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final ready = controller != null && controller.value.isInitialized && !_failed;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.dialogRadius),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight: MediaQuery.sizeOf(context).height * 0.62,
                  ),
                  child: ColoredBox(
                    color: AppColors.obsidian,
                    child: Center(
                      heightFactor: 1,
                      child: AspectRatio(
                        aspectRatio: ready ? controller.value.aspectRatio : 16 / 10,
                        child: ready
                            ? _Playback(
                                controller: controller,
                                onTogglePlay: () => _togglePlay(controller),
                              )
                            : Stack(
                                fit: StackFit.expand,
                                children: [
                                  NineNetworkImage(mallVideoPoster(widget.video), width: MediaQuery.sizeOf(context).width),
                                  const ColoredBox(color: Color(0x73000000)),
                                  Center(
                                    child: _failed
                                        ? Text(
                                            'Video belum bisa diputar. Periksa koneksi Anda.',
                                            textAlign: TextAlign.center,
                                            style: AppTextStyles.labelMedium
                                                .copyWith(color: AppColors.textInverse),
                                          )
                                        : const CircularProgressIndicator(
                                            color: AppColors.primary,
                                          ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: IconButton.filled(
                    tooltip: 'Tutup',
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0x99000000),
                      foregroundColor: AppColors.textInverse,
                    ),
                    icon: const Icon(TablerIcons.x, size: 18),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.video.title, style: AppTextStyles.tabularMedium),
                  const SizedBox(height: 4),
                  Text(
                    widget.video.description,
                    style: AppTextStyles.bodyCompact.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Playback extends StatelessWidget {
  final VideoPlayerController controller;
  final VoidCallback onTogglePlay;

  const _Playback({required this.controller, required this.onTogglePlay});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, value, player) => Stack(
        fit: StackFit.expand,
        children: [
          Semantics(
            button: true,
            label: value.isPlaying ? 'Jeda video' : 'Putar video',
            child: GestureDetector(onTap: onTogglePlay, child: player),
          ),
          if (!value.isPlaying)
            const IgnorePointer(
              child: Center(
                child: Icon(
                  TablerIcons.player_play_filled,
                  size: 44,
                  color: AppColors.textInverse,
                ),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: VideoProgressIndicator(
              controller,
              allowScrubbing: true,
              colors: const VideoProgressColors(playedColor: AppColors.primary),
            ),
          ),
        ],
      ),
      child: VideoPlayer(controller),
    );
  }
}
