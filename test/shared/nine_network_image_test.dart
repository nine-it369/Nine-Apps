import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/shared/widgets/media/nine_network_image.dart';

void main() {
  test('photos are requested at the size they are shown', () {
    expect(NineNetworkImage.pixelWidth(72, 3), 240);
    expect(NineNetworkImage.pixelWidth(200, 3), 720);
    expect(NineNetworkImage.pixelWidth(2000, 3), 1600);
  });

  test('only CDN files get a width', () {
    expect(
      NineNetworkImage.sizedUrl('https://directus.nine.co.id/assets/a?format=webp', 480),
      'https://directus.nine.co.id/assets/a?format=webp&width=480',
    );
    const other = 'https://example.com/qr.png?x=1';
    expect(NineNetworkImage.sizedUrl(other, 480), other);
  });
}
