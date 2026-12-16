import 'dart:io';
import 'dart:math';
import 'dart:ui';
import 'package:eye_close/night.dart';
import 'package:eye_close/scene.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('render the warning, attack and grip in each location', (
    tester,
  ) async {
    await tester.runAsync(() async {
      final art = await loadArt();
      final recorder = PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(230, 480);
      const scenes = [
        (Origin.bed, Ghost.mask),
        (Origin.bed, Ghost.crone),
        (Origin.ceiling, Ghost.weaver),
        (Origin.wardrobe, Ghost.mask),
        (Origin.wardrobe, Ghost.crone),
        (Origin.bed, Ghost.woman),
      ];
      for (final (row, (origin, ghost)) in scenes.indexed) {
        int seed = 0;
        Night n;
        do {
          n = Night(random: Random(seed++));
        } while ((n.origin != origin || n.ghost != ghost) && seed < 500);
        expect((n.origin, n.ghost), (origin, ghost));
        void draw(int col) {
          canvas.save();
          canvas.translate(size.width * col, size.height * row);
          Bedroom(
            art,
            n.elapsed / 1000,
            n,
            n.covered ? 1 : 0,
            0,
            false,
          ).paint(canvas, size);
          canvas.restore();
        }

        void until(Phase phase) {
          while (n.phase != phase && n.elapsed < 7000) {
            n.advance(5);
          }
          expect(n.phase, phase);
        }

        n.advance(1830);
        draw(0);
        until(Phase.lean);
        n.advance(480);
        draw(1);
        until(Phase.reach);
        draw(2);
        until(Phase.rush);
        n.advance(250);
        draw(3);
        n.hold(true);
        until(Phase.grip);
        n.advance(480);
        draw(4);
        n.hold(false);
        draw(5);
      }
      final picture = recorder.endRecording();
      final sheet = await picture.toImage(1380, 480 * scenes.length);
      final data = await sheet.toByteData(format: ImageByteFormat.png);
      File('build/preview.png').writeAsBytesSync(data!.buffer.asUint8List());
      picture.dispose();
      sheet.dispose();
      for (final im in art.values) {
        im.dispose();
      }
    });
  });
}
