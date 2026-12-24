import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../core/theme/app_colors.dart';

/// Photo from a URL or bundled asset, with a quiet placeholder while loading, when
/// the file is missing, and when there is no [url].
///
/// [width] is the widest size on screen. Files are downloaded and decoded at that
/// size: a product card needs 14 KB instead of 80 KB, and far less memory.
class NineNetworkImage extends StatelessWidget {
  /// The CDN keeps a copy per requested width, so ask only for these.
  static const _widths = [240, 480, 720, 1080, 1600];
  static const _directusFiles = 'https://directus.nine.co.id/assets/';

  final String url;
  final BoxFit fit;
  final double width;

  const NineNetworkImage(this.url, {super.key, required this.width, this.fit = BoxFit.cover});

  /// Photo by Directus file id.
  NineNetworkImage.directus(
    String? fileId, {
    Key? key,
    required double width,
    BoxFit fit = BoxFit.contain,
  }) : this(
          fileId == null || fileId.isEmpty
              ? ''
              : '$_directusFiles$fileId?format=webp&quality=80',
          key: key,
          width: width,
          fit: fit,
        );

  static int pixelWidth(double width, double pixelRatio) {
    final needed = width * pixelRatio;
    return _widths.firstWhere((step) => step >= needed, orElse: () => _widths.last);
  }

  /// [url] with the CDN's resize option; other hosts are left alone.
  static String sizedUrl(String url, int pixels) {
    final uri = Uri.tryParse(url);
    if (uri == null || !url.startsWith(_directusFiles)) return url;
    return uri.replace(
      queryParameters: {...uri.queryParameters, 'width': '$pixels'},
    ).toString();
  }

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return const _Placeholder();
    final pixels = pixelWidth(width, MediaQuery.devicePixelRatioOf(context));
    Widget error(BuildContext _, Object _, StackTrace? _) => const _Placeholder();
    if (url.startsWith('assets/')) {
      return Image.asset(url, fit: fit, cacheWidth: pixels, errorBuilder: error);
    }
    return Image.network(
      sizedUrl(url, pixels),
      fit: fit,
      cacheWidth: pixels,
      frameBuilder: (_, child, frame, sync) =>
          sync || frame != null ? child : const _Placeholder(),
      errorBuilder: error,
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) => const ColoredBox(
        color: AppColors.surfaceStudio,
        child: Center(child: Icon(TablerIcons.photo, size: 28, color: AppColors.textMuted)),
      );
}
