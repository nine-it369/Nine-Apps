import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Nine's own coloured icons (`assets/icons`, drawn by `tool/icons`), each with
/// the wash it sits on.
enum NineArt {
  booking(AppColors.primaryLight),
  spk(AppColors.amberWash),
  voucher(AppColors.coralWash),
  warranty(AppColors.blueWash),
  order(AppColors.amberWash),
  truck(AppColors.primaryLight),
  garage(AppColors.primaryLight),
  coin(AppColors.amberWash),
  address(AppColors.coralWash),
  family(AppColors.violetWash),
  devices(AppColors.primaryLight),
  link(AppColors.tealWash),
  care(AppColors.tealWash),
  profile(AppColors.blueWash),
  password(AppColors.amberWash),
  car(AppColors.primaryLight),
  motor(AppColors.primaryLight),
  whatsapp(AppColors.primaryLight),
  gps(AppColors.primaryLight),
  dashcam(AppColors.blueWash),
  lamp(AppColors.amberWash),
  health(AppColors.coralWash),
  headlamp(AppColors.blueWash),
  spot(AppColors.amberWash),
  strip(AppColors.violetWash),
  electric(AppColors.coralWash),
  interior(AppColors.violetWash),
  category(AppColors.primaryLight),
  emptyCart(AppColors.primaryLight, 'empty_cart'),
  trophy(AppColors.amberWash);

  const NineArt(this.wash, [this._file]);

  final Color wash;
  final String? _file;

  String get asset => 'assets/icons/${_file ?? name}.png';
}

/// One [NineArt] picture. Decorative: the label next to it names the action.
class NineArtImage extends StatelessWidget {
  final NineArt art;
  final double size;

  const NineArtImage(this.art, {super.key, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      art.asset,
      width: size,
      height: size,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    );
  }
}

/// [NineArt] on a rounded tile in its own wash.
class NineArtTile extends StatelessWidget {
  final NineArt art;
  final double size;

  const NineArtTile(this.art, {super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: art.wash,
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: NineArtImage(art, size: size * 0.62),
    );
  }
}
