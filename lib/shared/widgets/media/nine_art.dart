import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import '../../../core/theme/app_colors.dart';

/// Executive banking-grade monochrome iconography for Nine AutoSeries.
///
/// Crisp precision strokes in Obsidian (`AppColors.ink`) on subtle architectural
/// neutral surfaces (never cartoonish or candy-coloured), with an optional
/// signature Nine Lime Green (`AppColors.primary`) accent for hero dark tiles.
enum NineArt {
  booking(TablerIcons.calendar_check, accent: true),
  spk(TablerIcons.file_certificate),
  voucher(TablerIcons.ticket),
  warranty(TablerIcons.shield_check, accent: true),
  order(TablerIcons.package),
  truck(TablerIcons.truck_delivery),
  garage(TablerIcons.building_warehouse),
  coin(TablerIcons.coin, accent: true),
  address(TablerIcons.map_pin),
  family(TablerIcons.users_group),
  devices(TablerIcons.cpu),
  link(TablerIcons.qrcode),
  care(TablerIcons.headset),
  profile(TablerIcons.user),
  password(TablerIcons.lock),
  car(TablerIcons.car),
  motor(TablerIcons.motorbike),
  whatsapp(TablerIcons.brand_whatsapp),
  gps(TablerIcons.radar_2, accent: true),
  dashcam(TablerIcons.video),
  lamp(TablerIcons.bulb),
  health(TablerIcons.activity_heartbeat),
  headlamp(TablerIcons.brightness_up),
  spot(TablerIcons.sun_high),
  strip(TablerIcons.sparkles),
  electric(TablerIcons.bolt),
  interior(TablerIcons.armchair),
  category(TablerIcons.layout_grid),
  emptyCart(TablerIcons.shopping_bag),
  service(TablerIcons.tool, accent: true),
  trophy(TablerIcons.trophy, accent: true);

  const NineArt(this.icon, {this.accent = false});

  final IconData icon;

  /// Marks high-signal brand features for optional lime accent on obsidian surfaces.
  final bool accent;

  /// Neutral executive wash kept for API compatibility with existing callers/tests.
  Color get wash => AppColors.surfaceSubtle;

  /// Legacy asset path retained only for API compatibility.
  String get asset => 'assets/icons/$name.png';
}

/// Precision monochrome icon (banking/fintech clarity). Decorative when paired
/// with an adjacent text label.
class NineArtImage extends StatelessWidget {
  final NineArt art;
  final double size;
  final Color? color;

  const NineArtImage(this.art, {super.key, this.size = 24, this.color});

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Icon(
            art.icon,
            size: size * 0.88,
            color: color ?? AppColors.ink,
          ),
        ),
      ),
    );
  }
}

/// Refined architectural squircle tile with Obsidian precision iconography.
///
/// Use [dark] (`true`) for executive Obsidian Black cards (`#141518` fill with
/// crisp white or Nine Lime stroke), or default light platinum (`#F5F5F7` fill
/// with hairline border and Obsidian stroke) for calm banking-grade lists.
class NineArtTile extends StatelessWidget {
  final NineArt art;
  final double size;
  final bool dark;

  const NineArtTile(
    this.art, {
    super.key,
    this.size = 44,
    this.dark = false,
  });

  const NineArtTile.dark(
    this.art, {
    super.key,
    this.size = 44,
  }) : dark = true;

  @override
  Widget build(BuildContext context) {
    final bg = dark ? AppColors.obsidian : AppColors.surfaceSubtle;
    final border = dark
        ? AppColors.textInverse.withValues(alpha: 0.12)
        : AppColors.borderSubtle;
    final fg = dark
        ? (art.accent ? AppColors.primary : AppColors.textInverse)
        : AppColors.ink;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(size * 0.30),
        border: Border.all(color: border),
      ),
      child: Icon(
        art.icon,
        size: size * 0.48,
        color: fg,
      ),
    );
  }
}
