// Run with flutter test test/store_screenshots.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:eye_close/interface.dart';
import 'package:eye_close/main.dart';
import 'package:eye_close/night.dart';
import 'package:eye_close/scene.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'play and capture store screenshots at each viewport',
    (tester) async {
      SharedPreferences.setMockInitialValues({'sound': false});
      final art = (await tester.runAsync(() async {
        for (final (family, path) in [
          ('GowunBatang', 'assets/fonts/GowunBatang-Bold.ttf'),
          ('GowunDodum', 'assets/fonts/GowunDodum-Regular.ttf'),
          ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
        ]) {
          await (FontLoader(family)..addFont(rootBundle.load(path))).load();
        }
        return loadArt();
      }))!;
      final view = tester.view;
      addTearDown(view.resetPhysicalSize);
      addTearDown(view.resetDevicePixelRatio);
      final frame = GlobalKey();
      Future<void> tick(int ms) => tester.pump(Duration(milliseconds: ms));
      await tester.pumpWidget(
        RepaintBoundary(
          key: frame,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(
              brightness: Brightness.dark,
              scaffoldBackgroundColor: Colors.black,
              fontFamily: 'GowunDodum',
              colorSchemeSeed: red,
            ),
            home: Game(loadArtwork: () async => art),
          ),
        ),
      );
      await tick(100);
      await tick(350);

      Future<void> capture(String label, {String? fold}) async {
        for (final (folder, width, height, dpr) in [
          ('phone', 1080, 1920, 3.0),
          ('tablet-7', 1440, 2560, 2.4),
          if (fold == 'square') ('foldable', 1536, 1536, 2.0),
          if (fold == 'open') ('foldable', 1920, 1440, 2.0),
          if (fold == 'cover') ('foldable', 1200, 1920, 3.0),
        ]) {
          view.physicalSize = Size(width.toDouble(), height.toDouble());
          view.devicePixelRatio = dpr;
          await tester.pump();
          final boundary =
              frame.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final image = await boundary.toImage(pixelRatio: dpr);
            try {
              expect((image.width, image.height), (width, height));
              final data = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final file = File(
                'build/store-screenshots/$folder/$label-${width}x$height.png',
              );
              file.parent.createSync(recursive: true);
              file.writeAsBytesSync(data!.buffer.asUint8List());
              expect(file.lengthSync(), lessThan(8000000));
            } finally {
              image.dispose();
            }
          });
        }
      }

      await capture('01-home', fold: 'square');
      for (final easy in [true, false]) {
        await tester.tap(find.text(easy ? '이지 모드' : '하드 모드'));
        await tick(300);
        await tester.tap(find.text('게임 시작'));
        await tick(50);
        final n = tester.widget<Hud>(find.byType(Hud)).n;
        expect(n.easy, easy);
        final seen = <Origin>{};
        TestGesture? finger;
        var grip = false;
        for (var i = 0; i < 1400 && !n.choosing && n.ending == null; i++) {
          if (n.pulling) {
            await finger?.up();
            finger = null;
            if (n.phaseTime > 650 + n.taps * 190) {
              if (easy && n.escaped == 2 && n.taps == 2) {
                await capture('07-pull');
              }
              await tester.tapAt(tester.getCenter(find.byType(Game)));
            }
            await tick(50);
            continue;
          }
          if (easy &&
              n.phase == Phase.lean &&
              n.phaseProgress > .66 &&
              n.origin == Origin.ceiling &&
              seen.add(n.origin)) {
            await capture('02-ceiling', fold: 'open');
          }
          if (easy &&
              n.phase == Phase.rush &&
              n.phaseProgress > .33 &&
              n.origin == Origin.bed &&
              seen.add(n.origin)) {
            await capture('03-rush', fold: 'cover');
          }
          if (!easy &&
              n.phase == Phase.lean &&
              n.phaseProgress > .7 &&
              n.origin == Origin.wardrobe &&
              seen.add(n.origin)) {
            await capture('05-wardrobe');
          }
          if (finger == null &&
              n.phase == Phase.rush &&
              n.phaseProgress > .38) {
            finger = await tester.startGesture(
              tester.getCenter(find.byType(Game)),
            );
          }
          if (easy && !grip && n.phase == Phase.grip && n.phaseProgress > .58) {
            await capture('04-blanket');
            grip = true;
          }
          if (finger != null && !n.handOnQuilt) {
            await finger.up();
            finger = null;
          }
          await tick(50);
        }
        await finger?.up();
        expect(n.choosing, isTrue);
        expect(seen.length, easy ? 2 : 1);
        if (easy) {
          await tester.tap(find.text('아침 맞이하기'));
          await tick(1300);
          await tester.tap(find.text('처음으로'));
          await tick(300);
        } else {
          await capture('06-dawn');
        }
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
    timeout: const Timeout(Duration(minutes: 3)),
  );
}
