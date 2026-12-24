import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../core/theme/app_colors.dart';

/// Catalog photo by Directus file id, with a quiet placeholder while loading and
/// when the file is missing.
class NineDirectusImage extends StatelessWidget {
  final String? fileId;
  final BoxFit fit;

  const NineDirectusImage(this.fileId, {super.key, this.fit = BoxFit.contain});

  static String urlFor(String fileId) =>
      'https://directus.nine.co.id/assets/$fileId?format=webp&quality=80';

  @override
  Widget build(BuildContext context) {
    const placeholder = Center(
      child: Icon(TablerIcons.photo, size: 26, color: AppColors.textMuted),
    );
    final id = fileId;
    if (id == null || id.isEmpty) return placeholder;
    return Image.network(
      urlFor(id),
      fit: fit,
      frameBuilder: (_, child, frame, sync) =>
          sync || frame != null ? child : placeholder,
      errorBuilder: (_, _, _) => placeholder,
    );
  }
}
