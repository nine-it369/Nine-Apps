import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/config/env_config.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_radius.dart';
import '../../../core/theme/app_text_styles.dart';

/// Still OpenStreetMap picture around one point. Loads only the tiles in view, so it
/// is light enough for a scrolling page. Show an [OsmAttribution] next to it.
class OsmMapPreview extends StatelessWidget {
  static const _tileSize = 256.0;

  final double latitude;
  final double longitude;
  final int zoom;

  /// Where in the picture the point sits.
  final Alignment focus;

  /// Drawn centered on the point.
  final Widget marker;

  const OsmMapPreview({
    super.key,
    required this.latitude,
    required this.longitude,
    required this.marker,
    this.zoom = 16,
    this.focus = Alignment.center,
  });

  /// Web Mercator position in pixels at [zoom].
  static Offset project(double latitude, double longitude, int zoom) {
    final worldSize = _tileSize * (1 << zoom);
    final sinLat = math.sin(latitude * math.pi / 180);
    return Offset(
      (longitude + 180) / 360 * worldSize,
      (0.5 - math.log((1 + sinLat) / (1 - sinLat)) / (4 * math.pi)) * worldSize,
    );
  }

  static String tileUrl(int x, int y, int zoom) => EnvConfig.mapTileUrl
      .replaceFirst('{z}', '$zoom')
      .replaceFirst('{x}', '$x')
      .replaceFirst('{y}', '$y');

  /// Public link to the same point.
  static Uri link(double latitude, double longitude) => Uri.parse(
        'https://www.openstreetmap.org/?mlat=$latitude&mlon=$longitude#map=17/$latitude/$longitude',
      );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Peta lokasi kendaraan',
      child: RepaintBoundary(
        child: ColoredBox(
          color: AppColors.surfaceSubtle,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = constraints.biggest;
              final point = focus.alongSize(size);
              final origin = project(latitude, longitude, zoom) - point;
              final tilesPerSide = 1 << zoom;
              return Stack(
                clipBehavior: Clip.hardEdge,
                children: [
                  for (var y = (origin.dy / _tileSize).floor();
                      y * _tileSize < origin.dy + size.height;
                      y++)
                    if (y >= 0 && y < tilesPerSide)
                      for (var x = (origin.dx / _tileSize).floor();
                          x * _tileSize < origin.dx + size.width;
                          x++)
                        Positioned(
                          key: ValueKey((zoom, x, y)),
                          left: x * _tileSize - origin.dx,
                          top: y * _tileSize - origin.dy,
                          width: _tileSize,
                          height: _tileSize,
                          child: _Tile(tileUrl(x % tilesPerSide, y, zoom)),
                        ),
                  Positioned(
                    left: point.dx,
                    top: point.dy,
                    child: FractionalTranslation(
                      translation: const Offset(-0.5, -0.5),
                      child: marker,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final String url;

  const _Tile(this.url);

  @override
  Widget build(BuildContext context) => Image.network(
        url,
        // OpenStreetMap refuses clients that do not identify themselves.
        headers: const {'User-Agent': EnvConfig.mapUserAgent},
        fit: BoxFit.fill,
        excludeFromSemantics: true,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => const SizedBox.shrink(),
      );
}

/// Credit that the OpenStreetMap licence requires on every map.
class OsmAttribution extends StatelessWidget {
  static final _copyright = Uri.parse('https://www.openstreetmap.org/copyright');

  const OsmAttribution({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        link: true,
        child: GestureDetector(
          onTap: () => launchUrl(_copyright, mode: LaunchMode.externalApplication),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.surface.withValues(alpha: 0.9),
              borderRadius: AppRadius.pillRadius,
            ),
            child: Text(
              '© OpenStreetMap',
              style: AppTextStyles.caption.copyWith(color: AppColors.ink),
            ),
          ),
        ),
      );
}
