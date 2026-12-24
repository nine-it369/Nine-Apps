import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/shared/widgets/map/osm_map_preview.dart';

void main() {
  test('projects a coordinate to the tile that OpenStreetMap uses', () {
    // Reference: wiki.openstreetmap.org/wiki/Slippy_map_tilenames.
    final p = OsmMapPreview.project(-7.2892, 112.7124, 16);
    expect((p.dx / 256).floor(), 53286);
    expect((p.dy / 256).floor(), 34098);
    expect(OsmMapPreview.tileUrl(53286, 34098, 16), endsWith('/16/53286/34098.png'));
  });

  testWidgets('loads only the tiles in view and centers the marker', (tester) async {
    await tester.pumpWidget(
      const Center(
        child: SizedBox(
          width: 300,
          height: 300,
          child: OsmMapPreview(
            latitude: -7.2892,
            longitude: 112.7124,
            marker: SizedBox.square(key: Key('marker'), dimension: 20),
          ),
        ),
      ).wrapWithDirection(),
    );
    expect(find.byType(Image).evaluate().length, inInclusiveRange(4, 9));
    expect(
      tester.getCenter(find.byKey(const Key('marker'))),
      tester.getCenter(find.byType(OsmMapPreview)),
    );
  });
}

extension on Widget {
  Widget wrapWithDirection() => Directionality(textDirection: TextDirection.ltr, child: this);
}
