import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nine_apps/app.dart';
import 'package:nine_apps/core/di/injection.dart';

Future<void> font(String family, List<String> files) async {
  final l = FontLoader(family);
  for (final f in files) {
    l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
  }
  await l.load();
}

void main() {
  testWidgets('shots', (tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    tester.view.padding = const FakeViewPadding(top: 80);
    await tester.runAsync(() async {
      final f = ['Regular', 'Medium', 'SemiBold', 'Bold'].map((w) => 'assets/fonts/InstrumentSans-$w.ttf').toList();
      await font('InstrumentSans', f);
      await font('PlusJakartaSans', f);
      await font('packages/nine_ui_app/PlusJakartaSans', f);
      await font('MaterialIcons', ['D:/flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
      for (final e in Directory('C:/Users/admin/AppData/Local/Pub/Cache/hosted/pub.dev/flutter_tabler_icons-1.43.0').listSync(recursive: true).whereType<File>().where((e) => e.path.endsWith('.ttf'))) {
        await font('packages/flutter_tabler_icons/tabler-icons', [e.path]);
      }
    });
    await sl.reset();
    await configureDependencies();
    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: const NineApp()));
    Future<void> settle() async {
      for (var i = 0; i < 24; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 12)));
        await tester.pump(const Duration(milliseconds: 40));
      }
    }
    Future<void> shot(String n) async {
      await settle();
      final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final img = await b.toImage(pixelRatio: 1);
        final d = await img.toByteData(format: ui.ImageByteFormat.png);
        File('C:/Users/admin/AppData/Local/Temp/claude/s/009654642542/scratchpad/shots/n_$n.png').writeAsBytesSync(d!.buffer.asUint8List());
      });
    }
    await shot('home');
    await tester.tap(find.text('GPS Tracker').first);
    await shot('dev');
    await tester.tap(find.text('Smart Lamp BLE').last);
    await settle();
    await tester.tap(find.text('Honda HR-V').first);
    await shot('veh');
    await tester.tapAt(const Offset(200, 780));
    await settle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -520));
    await shot('home2');
    await tester.tap(find.text('Aksesoris').last);
    await shot('acc');
    await tester.tap(find.text('Mall').last);
    await shot('mall');
    await tester.tap(find.text('Profile').last);
    await shot('prof');
    await tester.takeException();
  });
}
