import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../core/theme/app_colors.dart';

/// Photo from a URL or bundled asset, with a refined architectural placeholder
/// (or optional [fallbackAsset]) when loading, missing, or unreachable.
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
  final String? fallbackAsset;
  final IconData placeholderIcon;

  const NineNetworkImage(
    this.url, {
    super.key,
    required this.width,
    this.fit = BoxFit.cover,
    this.fallbackAsset,
    this.placeholderIcon = TablerIcons.car,
  });

  /// Photo by Directus file id.
  NineNetworkImage.directus(
    String? fileId, {
    Key? key,
    required double width,
    BoxFit fit = BoxFit.contain,
    String? fallbackAsset,
    IconData placeholderIcon = TablerIcons.tool,
  }) : this(
          fileId == null || fileId.isEmpty
              ? ''
              : '$_directusFiles$fileId?format=webp&quality=80',
          key: key,
          width: width,
          fit: fit,
          fallbackAsset: fallbackAsset,
          placeholderIcon: placeholderIcon,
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

  Widget _fallback(int pixels) {
    final asset = fallbackAsset;
    if (asset != null && asset.isNotEmpty) {
      return Image.asset(
        asset,
        fit: fit,
        cacheWidth: pixels,
        errorBuilder: (_, _, _) => _Placeholder(icon: placeholderIcon),
      );
    }
    return _Placeholder(icon: placeholderIcon);
  }

  @override
  Widget build(BuildContext context) {
    final pixels = pixelWidth(width, MediaQuery.devicePixelRatioOf(context));
    if (url.isEmpty) return _fallback(pixels);
    Widget error(BuildContext _, Object _, StackTrace? _) => _fallback(pixels);
    if (url.startsWith('assets/')) {
      return Image.asset(url, fit: fit, cacheWidth: pixels, errorBuilder: error);
    }
    return Image.network(
      sizedUrl(url, pixels),
      fit: fit,
      cacheWidth: pixels,
      frameBuilder: (_, child, frame, sync) =>
          sync || frame != null ? child : _fallback(pixels),
      errorBuilder: error,
    );
  }
}

class _Placeholder extends StatelessWidget {
  final IconData icon;

  const _Placeholder({required this.icon});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.obsidian, AppColors.headerCarbon],
          ),
        ),
        child: Center(
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.textInverse.withValues(alpha: 0.06),
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColors.textInverse.withValues(alpha: 0.14),
              ),
            ),
            child: Icon(
              icon,
              size: 18,
              color: AppColors.primary.withValues(alpha: 0.85),
            ),
          ),
        ),
      );
}
