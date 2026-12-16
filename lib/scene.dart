import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'night.dart';

typedef Artwork = Map<String, ui.Image>;

enum _Pose { watch, warning, reach, face }

Future<Artwork> loadArt() async {
  const files = [
    'room',
    'logo',
    'quilt',
    'stalk',
    'lean',
    'strike',
    'empty',
    'hang',
    'dive',
    'wardrobe',
    'mask',
    'weaver',
    'crone',
    'pressure',
    'inside',
    'face',
    'dawn',
  ];
  final images = await Future.wait(
    files.map((name) async {
      final data = await rootBundle.load('assets/art/$name.png');
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        targetWidth: name == 'logo' ? 1024 : null,
      );
      try {
        return MapEntry(name, (await codec.getNextFrame()).image);
      } finally {
        codec.dispose();
      }
    }),
  );
  return Map.fromEntries(images);
}

class Bedroom extends CustomPainter {
  Bedroom(this.art, this.time, this.night, this.lift, this.sinceEnd, this.wide);
  final Artwork art;
  final double time, lift, sinceEnd;
  final Night? night;
  final bool wide;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final screen = Offset.zero & size;
    final n = night;
    final end = n?.ending;
    final pulse = sin(time * 1.7);
    canvas.clipRect(screen);

    void image(
      String name, {
      double scale = 1,
      double opacity = 1,
      double y = 0,
      double x = 0,
      Rect? dest,
      BlendMode blend = BlendMode.srcOver,
    }) {
      final im = art[name]!;
      final original = Size(im.width.toDouble(), im.height.toDouble());
      final bounds =
          dest ??
          Rect.fromCenter(
            center: screen.center + Offset(x, y),
            width: w * scale,
            height: h * scale,
          );
      final src = applyBoxFit(BoxFit.cover, original, bounds.size).source;
      canvas.drawImageRect(
        im,
        Alignment.center.inscribe(src, Offset.zero & original),
        bounds,
        Paint()
          ..filterQuality = FilterQuality.low
          ..blendMode = blend
          ..color = Colors.white.withValues(alpha: opacity.clamp(0, 1)),
      );
    }

    void shade(Gradient gradient) {
      canvas.drawRect(screen, Paint()..shader = gradient.createShader(screen));
    }

    if (end == Ending.dawn || n?.choosing == true) {
      image('dawn');
    } else if (end != null) {
      final rush = Curves.easeOutCubic.transform((sinceEnd / .28).clamp(0, 1));
      final shake = max(0.0, 1 - sinceEnd * 1.8);
      final dark = end == Ending.suffocated;
      final dx = w * .021 * shake * sin(time * 84);
      final dy = h * .013 * shake * sin(time * 63);
      if (dark || n!.ghost == Ghost.woman) {
        image(
          dark ? 'inside' : 'face',
          scale: 1.06 + rush * (dark ? 1.55 : .15),
          x: dx,
          y: dy,
        );
      } else {
        canvas.drawColor(Colors.black, BlendMode.srcOver);
        final d = h * (1.02 + .19 * rush);
        _sprite(
          canvas,
          n.ghost,
          _Pose.face,
          Offset(w / 2 + dx, h * .5 + dy),
          d,
        );
      }
      canvas.drawColor(
        const Color(0xffe22019).withValues(alpha: shake * .20),
        BlendMode.srcOver,
      );
    } else {
      if (lift < 1) {
        void background(String name, [double opacity = 1]) {
          image(
            name,
            opacity: opacity,
            scale: 1.012 + .006 * pulse,
            y: h * .002 * sin(time * 1.2),
            x: w * .002 * cos(time * .85),
          );
        }

        background(n == null ? 'room' : 'empty');
        if (n != null &&
            n.origin == Origin.wardrobe &&
            n.ghost == Ghost.woman) {
          final open = switch (n.phase) {
            Phase.stalking => Curves.easeInOut.transform(
              ((n.phaseProgress - .24) / .48).clamp(0, 1),
            ),
            Phase.lean => 1.0,
            Phase.recoil => 1 - Curves.easeOut.transform(n.phaseProgress),
            Phase.vanish => max(0.0, 1 - n.phaseTime / 110),
            _ => 0.0,
          };
          if (open > 0) background('wardrobe', open);
        }
        if (n != null) {
          _drawApparition(canvas, size, n);
          if (n.phase == Phase.lean || n.reaching) {
            // A feint and a real attack start with the same red spill.
            final strength = n.phase == Phase.lean
                ? min(1.0, n.phaseTime / 180)
                : 1.0;
            shade(
              RadialGradient(
                radius: 1.04,
                colors: [
                  Colors.transparent,
                  const Color(
                    0xffc20f08,
                  ).withValues(alpha: strength * (.64 + .10 * sin(time * 6))),
                ],
              ),
            );
          }
        }
        // Dust caught in the light from the doorway.
        final dust = Paint();
        for (var i = 1; i <= 46; i++) {
          final dx = (.5 + .38 * sin(i * 332) + .025 * sin(i + time * .45));
          final dy = .29 + .46 * ((i * .618 - time * .012) % 1);
          dust.color = const Color(
            0xffc6f3fa,
          ).withValues(alpha: .12 + .11 * sin(time + 2 * i));
          canvas.drawCircle(
            Offset(w * dx, h * dy),
            (.0006 + i % 4 * .00045) * w,
            dust,
          );
        }
        if (n != null) {
          final rise = Curves.easeInOut.transform(lift);
          final quiltWidth = w * (1.08 + .54 * rise);
          final top = h * (.672 - .99 * rise + .004 * pulse);
          // Keep the far side of the bed hidden below the moving fabric.
          final seam = top + quiltWidth;
          if (seam < h) {
            canvas.drawRect(
              Rect.fromLTRB(0, seam - 1, w, h),
              Paint()..color = Colors.black,
            );
          }
          image(
            'quilt',
            dest: Rect.fromLTWH(
              (w - quiltWidth) / 2,
              top,
              quiltWidth,
              quiltWidth,
            ),
          );
          if (lift > 0) {
            canvas.drawColor(
              Colors.black.withValues(alpha: rise),
              BlendMode.srcOver,
            );
          }
        }
      }
      if (n != null && lift > .5) {
        final depth = 1 - n.breath;
        final alpha = (lift * 2 - 1);
        image(
          'inside',
          scale: 1 + depth * depth * .92,
          opacity: alpha * (.22 + depth * .78),
        );
        // Hide the eyes at first. The creature emerges as air runs out.
        if (depth < .6) {
          shade(
            RadialGradient(
              radius: .54,
              center: const Alignment(0, -.06),
              colors: [
                Colors.black.withValues(alpha: alpha * (1 - depth / .6)),
                Colors.transparent,
              ],
            ),
          );
        }
      }
      if (n != null && n.handOnQuilt && lift > .55) {
        _drawHand(canvas, size, n, (lift - .55) / .45);
      }
      if (n != null && n.resisting) {
        // Reveal the same attacker above the moving edge of the blanket.
        final tug = n.pulling
            ? Curves.easeOut.transform((n.phaseTime / 300).clamp(0, 1)) *
                  (.30 +
                      .68 * n.phaseProgress -
                      .44 * n.taps / n.tapGoal -
                      .065 * n.tapKick +
                      .018 * sin(time * 32))
            : .18 * (1 - Curves.easeOut.transform(n.phaseProgress));
        final edge = h * .56 * tug.clamp(0, 1);
        final width = w * 1.2;
        final top = edge * .90 - width * .09;
        final faceY = edge * .50 + w * .16;
        canvas.save();
        // Extend the face behind the fabric so the quilt itself defines the edge.
        canvas.clipRect(Rect.fromLTWH(0, 0, w, top + width * .32));
        canvas.drawColor(Colors.black, BlendMode.srcOver);
        if (n.ghost == Ghost.woman) {
          image('face', dest: Rect.fromLTWH(0, faceY - w * .46, w, w));
        } else {
          _sprite(
            canvas,
            n.ghost,
            _Pose.face,
            Offset(w * .5, faceY),
            w * (1.05 + .22 * tug),
            mirror: n.fromLeft,
          );
        }
        canvas.drawColor(const Color(0x35ad0e05), BlendMode.srcOver);
        canvas.restore();
        image('quilt', dest: Rect.fromLTWH(-w * .1, top, width, width));
      }
    }
    shade(
      const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Color(0x99000000),
          Colors.transparent,
          Colors.transparent,
          Color(0xf5000000),
        ],
        stops: [0, .26, .64, 1],
      ),
    );
    if (wide) {
      shade(
        const LinearGradient(
          colors: [
            Colors.black,
            Colors.transparent,
            Colors.transparent,
            Colors.black,
          ],
          stops: [0, .11, .89, 1],
        ),
      );
    }
  }

  void _drawApparition(Canvas c, Size size, Night n) {
    final w = size.width, h = size.height;
    if (n.ghost != Ghost.woman) {
      _drawVisitor(c, size, n);
    } else {
      switch (n.origin) {
        case Origin.bed:
          _drawBed(c, size, n);
        case Origin.ceiling:
          _drawCeiling(c, size, n);
        case Origin.wardrobe:
          if (n.reaching || n.phase == Phase.grip) {
            _drawWardrobeRush(c, size, n);
          }
      }
    }
    _drawLights(c, w, h, n);
  }

  // Each sheet has four poses. Inset the source to avoid sampling a neighbour.
  void _sprite(
    Canvas c,
    Ghost ghost,
    _Pose pose,
    Offset center,
    double d, {
    double angle = 0,
    bool mirror = false,
  }) {
    final im = art[ghost.name]!;
    final w = im.width / 2, h = im.height / 2;
    final src = Rect.fromLTWH(
      pose.index % 2 * w,
      pose.index ~/ 2 * h,
      w,
      h,
    ).deflate(2);
    c.save();
    c.translate(center.dx, center.dy);
    if (mirror) c.scale(-1, 1);
    c.rotate(angle);
    c.drawImageRect(
      im,
      src,
      Rect.fromLTWH(-d / 2, -d / 2, d, d),
      Paint()..filterQuality = FilterQuality.low,
    );
    c.restore();
  }

  void _drawVisitor(Canvas c, Size size, Night n) {
    final w = size.width, h = size.height;
    final t = n.phaseProgress;
    final pose = switch (n.phase) {
      Phase.lean => _Pose.warning,
      Phase.decoy || Phase.reach || Phase.rush || Phase.grip => _Pose.reach,
      _ => _Pose.watch,
    };
    final approach = switch (n.phase) {
      Phase.stalking => .78 * Curves.easeInOut.transform(t),
      Phase.lean => .78 + .22 * Curves.easeOut.transform(t),
      Phase.recoil => 1 - Curves.easeInOut.transform(t),
      Phase.vanish => 0.0,
      _ => 1.0,
    };
    final rush = n.phase == Phase.rush
        ? t
        : n.phase == Phase.grip
        ? 1.0
        : 0.0;
    final surge = rush * (.68 + .92 * rush);
    final side = n.fromLeft ? -1.0 : 1.0;
    final extent = min(w * 1.09, h * .54);
    if (n.ghost == Ghost.weaver) {
      // Its long arm forms a pivot on the ceiling. The diving pose accelerates down.
      final d = extent * (.80 + .12 * approach + .67 * surge);
      final swing = pose == _Pose.warning ? .14 * sin(pi * t) : 0.0;
      final cx =
          w *
              (.50 +
                  side * (.17 - .11 * approach + .04 * n.lane) * (1 - rush)) +
          side * d * .10 * rush;
      final top = -d * (.98 * (1 - approach) + .04 + .18 * surge);
      _sprite(
        c,
        n.ghost,
        pose,
        Offset(cx, top + d / 2),
        d,
        mirror: !n.fromLeft,
        angle: swing + .025 * sin(3 * time),
      );
      return;
    }
    final cabinet = n.origin == Origin.wardrobe;
    final crouching = n.ghost == Ghost.crone && pose == _Pose.watch;
    final entry = cabinet ? (1 - approach) * w * .85 : 0.0;
    final creep = crouching ? sin(approach * pi * 3) * .045 : .0;
    final d = extent * (.71 + .20 * approach + surge);
    final x =
        w *
            (.50 +
                (cabinet ? .22 : .15 * n.lane) *
                    (1 - Curves.easeOut.transform(rush)) +
                creep) +
        entry +
        (cabinet ? -1 : side) * d * (n.ghost == Ghost.crone ? .16 : .10) * rush;
    final foot =
        h * (.766 + .005 * sin(3 * time) + (crouching ? .04 : 0)) +
        extent * surge * .73;
    _sprite(
      c,
      n.ghost,
      pose,
      Offset(x, foot - d / 2),
      d,
      mirror: !cabinet && !n.fromLeft,
      angle: cabinet ? -.22 * (1 - rush) : creep,
    );
  }

  void _drawCeiling(Canvas c, Size size, Night n) {
    final w = size.width, h = size.height;
    final t = n.phaseProgress;
    final side = n.fromLeft ? -1.0 : 1.0;
    final peek = switch (n.phase) {
      Phase.stalking =>
        .89 * Curves.easeInOut.transform((t * 1.25).clamp(0, 1)),
      Phase.lean => .89 + .11 * Curves.easeOut.transform(t),
      Phase.recoil => 1 - Curves.easeIn.transform(t),
      _ => 1.0,
    };
    final fall = n.phase == Phase.rush
        ? t * (.4 + .6 * t)
        : n.phase == Phase.grip
        ? 1.0
        : 0.0;
    final committed = n.reaching || n.phase == Phase.grip;
    final img = art[committed ? 'dive' : 'hang']!;
    final d = min(w * 1.24, h * .63) * (.8 + .2 * peek + 1.06 * fall);
    final x =
        w *
        (.5 +
            (side * (.29 - .18 * peek) + .045 * n.lane + .022 * sin(time * 3)) *
                (1 - fall));
    final y = -d * (.99 * (1 - peek) + .025 + .05 * fall);
    c.save();
    c.translate(x, y);
    if (!n.fromLeft) c.scale(-1, 1);
    c.rotate(.04 * sin(time * 2.4) * (1 - fall));
    c.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromLTWH(-d / 2, 0, d, d * img.height / img.width),
      Paint()..filterQuality = FilterQuality.low,
    );
    c.restore();
  }

  void _drawWardrobeRush(Canvas c, Size size, Night n) {
    final w = size.width, h = size.height;
    final t = n.phase == Phase.grip
        ? 1.0
        : n.phase == Phase.rush
        ? n.phaseProgress
        : 0.0;
    final img = art['strike']!;
    final d = min(w * 1.03, h * .56) * (.86 + t * (.9 + 1.15 * t));
    // Track the eyes across the bed from the right-hand door.
    final eyes = Offset(
      w * (.80 - .32 * Curves.easeOut.transform(t)),
      h * (.445 - .055 * sin(pi * t) + .014 * n.lane),
    );
    c.save();
    c.translate(eyes.dx, eyes.dy);
    c.rotate(-.20 * (1 - t));
    c.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromLTWH(-.62 * d, -.29 * d, d, d * img.height / img.width),
      Paint()..filterQuality = FilterQuality.low,
    );
    c.restore();
  }

  void _drawBed(Canvas c, Size size, Night n) {
    final w = size.width, h = size.height;
    final t = n.phaseProgress;
    final left = n.fromLeft;
    final reach = n.reaching || n.phase == Phase.grip;
    final lean = n.phase == Phase.lean;
    final img =
        art[reach
            ? 'strike'
            : lean
            ? 'lean'
            : 'stalk']!;
    final lunge = n.phase == Phase.grip
        ? 1.0
        : n.phase == Phase.rush
        ? t
        : 0.0;
    final anticipation = switch (n.phase) {
      Phase.stalking => .55 * Curves.easeInOut.transform(t),
      Phase.lean => .55 + .45 * Curves.easeOut.transform(t),
      Phase.recoil => 1 - Curves.easeOut.transform(t),
      _ => 1.0,
    };
    // The hand is held out for a beat. Actual movement towards the player
    // starts at the exact beginning of the scoring window.
    final surge = lunge * (.65 + 1.2 * lunge);
    final extent = min(w * 1.02, h * .52);
    final d = extent * (.69 + .24 * anticipation + surge + .02 * sin(time * 3));
    final foot = h * .795 + extent * surge * .65;
    final cx =
        w * (.50 + .13 * n.lane * (1 - lunge) + .014 * sin(time * 2)) +
        (left ? -1 : 1) * d * .073 * lunge;
    final shadow = Paint()
      ..color = const Color(0xc0000000)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
    c.drawOval(
      Rect.fromCenter(
        center: Offset(cx, foot - d * .12),
        width: d * .97,
        height: d * .24,
      ),
      shadow,
    );
    c.save();
    c.translate(cx, foot);
    if (!left) c.scale(-1, 1);
    c.drawImageRect(
      img,
      Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()),
      Rect.fromLTWH(-d / 2, -d, d, d),
      Paint()..filterQuality = FilterQuality.low,
    );
    c.restore();
  }

  void _drawLights(Canvas c, double w, double h, Night n) {
    // The window slowly catches the light of dawn with each precise dodge.
    for (int i = 0; i < n.lights; i++) {
      final pos = Offset(
        w * (.07 + .032 * sin(i * 2.8 + time)),
        h * (.36 + .05 * i + .006 * sin(time * 2 + i)),
      );
      final glow = Rect.fromCircle(center: pos, radius: w * .085);
      c.drawOval(
        glow,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xeaffdf8b), Color(0x60ffb143), Colors.transparent],
            stops: [0, .15, 1],
          ).createShader(glow),
      );
      c.drawCircle(pos, w * .004, Paint()..color = const Color(0xffffe5b5));
    }
  }

  // Backlit imprint on the fabric, separate from the creature inside.
  void _drawHand(Canvas c, Size size, Night n, double alpha) {
    final w = size.width, h = size.height;
    final grip = n.phase == Phase.grip;
    final weight = grip
        ? 1.0
        : n.phase == Phase.rush
        ? .48 + .52 * n.phaseProgress
        : .48;
    final print = art['pressure']!;
    final sign = n.fromLeft ? -1.0 : 1.0;
    final press = grip
        ? Curves.easeOut.transform((n.phaseTime / 170).clamp(0, 1))
        : 0.0;
    final drag = grip ? n.phaseProgress : 0.0;
    final tremor = sin(26 * time) * sin(4 * time) * .004 * press;
    final center = Offset(
      w *
          (n.origin == Origin.wardrobe
              ? .76 - .20 * weight - .085 * drag
              : .5 + sign * (.045 + .042 * drag)),
      h * (.35 + .025 * drag + .008 * press + tremor),
    );
    final angle = switch (n.origin) {
      Origin.ceiling => pi,
      Origin.wardrobe => -1.12,
      Origin.bed => sign * .16,
    };
    final d = min(w * .90, h * .44) * (.81 + .12 * weight + .07 * press);
    final bounds = Rect.fromCenter(center: Offset.zero, width: d, height: d);
    c.save();
    c.translate(center.dx, center.dy);
    c.rotate(angle + sign * (.055 * drag + tremor));
    if (!n.fromLeft) c.scale(-1, 1);
    // Feather the edge into the blanket while keeping the pressure marks opaque.
    c.saveLayer(
      bounds,
      Paint()
        ..color = Colors.white.withValues(
          alpha: alpha * (.68 + .21 * weight + .09 * press),
        ),
    );
    c.drawImageRect(
      print,
      Rect.fromLTWH(0, 0, print.width.toDouble(), print.height.toDouble()),
      bounds,
      Paint()..filterQuality = FilterQuality.low,
    );
    c.drawRect(
      bounds,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = const RadialGradient(
          colors: [Colors.white, Colors.transparent],
          stops: [.77, 1],
        ).createShader(bounds),
    );
    c.restore();
    c.restore();
  }

  @override
  bool shouldRepaint(Bedroom oldDelegate) => true;
}

class TitlePaint extends CustomPainter {
  TitlePaint(this.logo);
  final ui.Image logo;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawImageRect(
      logo,
      Rect.fromLTWH(0, 0, logo.width.toDouble(), logo.height.toDouble()),
      Offset.zero & size,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..blendMode = BlendMode.screen,
    );
  }

  @override
  bool shouldRepaint(TitlePaint oldDelegate) => oldDelegate.logo != logo;
}

/// Ragged pigment edges with a smoother central area behind the lettering.
class Brush extends CustomPainter {
  const Brush();
  @override
  void paint(Canvas c, Size s) {
    final random = Random(924);
    final brush = Paint();
    final width = s.width, h = s.height;
    brush.shader = const LinearGradient(
      colors: [Color(0xff921414), Color(0xffc12720), Color(0xff90120e)],
    ).createShader(Offset.zero & s);
    final path = Path();
    for (var i = 0; i <= 100; i++) {
      final y = h * i / 100;
      final x = (1 - i / 100) * .036 * width;
      final tip = random.nextDouble() * width * .045;
      if (i == 0) {
        path.moveTo(x + tip, y);
      } else {
        path.lineTo(x + tip, y);
      }
    }
    for (var i = 100; i >= 0; i--) {
      path.lineTo(
        width - i * .00036 * width - random.nextDouble() * width * .045,
        h * i / 100,
      );
    }
    c.drawPath(path..close(), brush);
    for (var i = 0; i < 60; i++) {
      final y = (i % 2 == 0 ? h : 0) + random.nextDouble() * 6 - 3;
      final x = random.nextDouble() * .9 * width;
      c.drawLine(
        Offset(x, y),
        Offset(x + random.nextDouble() * .10 * width, y - .6),
        brush..strokeWidth = random.nextDouble() * 1.3,
      );
    }
    brush.shader = null;
    for (var i = 0; i < 400; i++) {
      final pos = Offset(width * random.nextDouble(), h * random.nextDouble());
      brush.color = i % 3 == 0
          ? const Color(0x36ff9990)
          : const Color(0x49050000);
      c.drawLine(
        pos,
        pos + Offset(random.nextDouble() * 3, -.1),
        brush..strokeWidth = random.nextDouble(),
      );
    }
  }

  @override
  bool shouldRepaint(Brush oldDelegate) => false;
}
