import 'dart:math' as math;
import 'dart:ui';

import 'endless_course.dart';
import 'pixel_art.dart';

enum WorldSprite {
  sauce(12, 18, 4),
  crate(18, 18, 4),
  token(16, 16, 4),
  emptyCrate(18, 18, 1);

  const WorldSprite(this.width, this.height, this.frames);

  final double width;
  final double height;
  final int frames;
}

class WorldArt {
  WorldArt(this.backdrop, this.crumb, this.objects);

  final Image backdrop;
  final Image crumb;
  final Image objects;
  final _pixelPaint = Paint()
    ..filterQuality = FilterQuality.none
    ..isAntiAlias = false;

  void drawBackdrop(
    Canvas canvas,
    Rect viewport,
    double camera,
    double time,
    CourseClimate climate, {
    Color? light,
  }) {
    final paint = Paint()
      ..filterQuality = FilterQuality.none
      ..isAntiAlias = false
      ..colorFilter = ColorFilter.mode(
        light ?? climate.light,
        BlendMode.modulate,
      );
    final offsets = [
      0.0,
      camera * .18 + 16 + math.sin(time / 18) * 14,
      camera * .28,
      camera * .48,
      camera * .68,
    ];
    final span = backdrop.width.toDouble();
    for (var layer = 0; layer < offsets.length; layer++) {
      var drawn = 0.0;
      final scroll = offsets[layer].roundToDouble();
      while (drawn < viewport.width) {
        final cursor = scroll + drawn;
        final tile = (cursor / span).floor();
        final local = cursor % span;
        final flip = tile.isOdd;
        final amount = math.min(viewport.width - drawn, span - local);
        final source = Rect.fromLTWH(
          flip ? span - local - amount : local,
          layer * viewport.height,
          amount,
          viewport.height,
        );
        final destination = Rect.fromLTWH(drawn, 0, amount, viewport.height);
        canvas.save();
        if (flip) {
          canvas.translate(destination.left + destination.right, 0);
          canvas.scale(-1, 1);
        }
        canvas.drawImageRect(backdrop, source, destination, paint);
        canvas.restore();
        drawn += amount;
      }
      if (layer == 0 && climate.stars > 0) {
        final starColor = const Color(0xffe9ecff)
            .withValues(alpha: climate.stars);
        for (var i = 0; i < 34; i++) {
          final x = (i * 107 + 31) % viewport.width;
          final y = (i * i * 3 + i * 7 + 11) % 107.0;
          pixelRect(canvas, x, y, i % 8 == 0 ? 2 : 1, 1, starColor);
        }
      }
    }
  }

  Picture bakeSegment(SegmentPlan plan, int index) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final textureOffset = 16 + (index % 3) * SegmentPlan.width;
    for (final floor in plan.ground) {
      _drawCrumb(canvas, floor, sourceX: textureOffset);
    }
    for (final ledge in plan.ledges) {
      final attached = ledge.bottom == SegmentPlan.floor;
      if (attached) {
        _drawCrumb(
          canvas,
          Rect.fromLTWH(ledge.left, ledge.bottom, ledge.width, 6),
          sourceX: textureOffset,
          sourceY: 9,
        );
      }
      _drawLedge(canvas, ledge, attached: attached, sourceX: textureOffset);
    }
    return recorder.endRecording();
  }

  void drawLoose(Canvas canvas, Rect box, bool warning) {
    pixelRect(canvas, box.left, box.top, box.width, box.height, ink);
    pixelRect(
      canvas,
      box.left + 1,
      box.top,
      box.width - 2,
      2,
      warning ? const Color(0xffffbd65) : const Color(0xffd99454),
    );
    for (var x = box.left + 5; x < box.right - 3; x += 6) {
      pixelRect(
        canvas,
        x,
        box.top + 2,
        3,
        warning ? 2 : 3,
        const Color(0xff8c5231),
      );
    }
  }

  void drawSprite(
    Canvas canvas,
    WorldSprite sprite,
    Offset position, {
    int frame = 0,
  }) {
    final cell = (frame % sprite.frames) * 20.0;
    canvas.drawImageRect(
      objects,
      Rect.fromLTWH(cell, sprite.index * 20, sprite.width, sprite.height),
      Rect.fromLTWH(position.dx, position.dy, sprite.width, sprite.height),
      _pixelPaint,
    );
  }

  Picture bakeTerrain(List<Rect> platforms, Rect burger, List<Rect> bricks) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final floor = platforms.first;
    _drawCrumb(canvas, floor);
    for (final ledge in platforms.skip(1)) {
      final attached = ledge.bottom == floor.top;
      if (attached) {
        // Continue the dark crumb across the joint instead of leaving a crust stripe.
        _drawCrumb(
          canvas,
          Rect.fromLTWH(ledge.left, floor.top, ledge.width, 6),
          sourceY: 9,
        );
      }
      if (ledge == burger) {
        _drawBurger(canvas, ledge);
      } else {
        _drawLedge(canvas, ledge, attached: attached);
      }
    }
    for (final brick in bricks) {
      drawBrickBlock(canvas, brick);
    }
    return recorder.endRecording();
  }

  void _drawCrumb(
    Canvas canvas,
    Rect box, {
    double sourceX = 0,
    double sourceY = 0,
  }) {
    canvas.drawImageRect(
      crumb,
      Rect.fromLTWH(box.left + sourceX, sourceY, box.width, box.height),
      box,
      _pixelPaint,
    );
  }

  void _drawLedge(
    Canvas canvas,
    Rect box, {
    required bool attached,
    double sourceX = 0,
  }) {
    _drawCrumb(canvas, box, sourceX: sourceX);
    final left = box.left;
    final top = box.top;
    pixelRect(canvas, left, top, box.width, 1, const Color(0xffffd181));
    pixelRect(
      canvas,
      left,
      top + 1,
      1,
      box.height - 1,
      const Color(0xff8e4f2d),
    );
    pixelRect(canvas, box.right - 1, top + 1, 1, box.height - 1, ink);
    if (!attached) {
      pixelRect(canvas, left, box.bottom - 2, box.width, 2, ink);
      pixelRect(
        canvas,
        left + 2,
        box.bottom - 3,
        box.width - 4,
        1,
        const Color(0xff9f5934),
      );
    }
  }

  void _drawBurger(Canvas canvas, Rect box) {
    // The crust starts at the exact collision surface, including both ends.
    canvas.save();
    canvas.translate(box.left, box.top);
    void band(double start, double y, double end, double h, Color color) {
      pixelRect(canvas, start, y, end - start, h, color);
    }

    const toast = Color(0xff9c4d2d);
    const bread = Color(0xffd78741);
    const gold = Color(0xffefa94f);
    const baked = Color(0xfff8c579);
    const bright = Color(0xffffdfa0);
    const salad = Color(0xff768341);
    const cheese = Color(0xffffc452);
    const sauce = Color(0xffb74932);
    const meat = Color(0xff683323);
    final w = box.width;

    band(0, 0, w, box.height, ink);
    band(0, 0, w, 1, bread);
    band(3, 1, w - 3, 4, baked);
    band(1, 5, w - 1, 12, gold);
    band(2, 5, 6, 11, bread);
    band(w - 8, 4, w - 1, 13, bread);
    band(3, 16, w - 3, 4, bread);
    band(2, 19, w - 2, 2, toast);
    band(8, 2, w - 8, 1, bright);
    band(6, 3, 9, 1, bright);
    for (final (x, y) in [
      (11.0, 10.0),
      (18.0, 6.0),
      (26.0, 13.0),
      (32.0, 8.0),
      (40.0, 5.0),
      (45.0, 12.0),
      (52.0, 8.0),
      (58.0, 14.0),
      (64.0, 6.0),
      (73.0, 10.0),
    ]) {
      band(x, y + 1, x + 3, 1, bread);
      band(x, y, x + 2, 1, bright);
    }

    band(1, 21, w - 1, 3, salad);
    band(2, 27, w - 2, 7, meat);
    band(1, 24, w - 1, 3, cheese);
    band(2, 34, w - 2, 3, sauce);
    band(1, 38, w - 1, 5, meat);
    band(1, 43, w - 1, 4, bread);
    band(2, 44, w - 2, 1, baked);
    band(2, 47, w - 2, 3, gold);
    band(5, 50, w - 5, 2, toast);

    for (var i = 0; i < 10; i++) {
      final x = 3.0 + i * 8;
      band(x, 21, x + 4, 1, const Color(0xffa6ab58));
      band(x + 3, 23, x + 7, 1 + i % 2, salad);
      band(x + 1 + i % 2, 26, x + 5, 2 + i % 3, cheese);
      band(x, 30 + i % 3, x + 5, 1, const Color(0xff995439));
      band(x + 2, 35, x + 4, 1, const Color(0xffec754a));
      band(x + 1, 39 + i % 2, x + 6, 1, const Color(0xff925138));
      band(x + 2, 47 + i % 2, x + 4, 1, bread);
    }
    canvas.restore();
  }

  void drawPowerMark(Canvas canvas, Rect box, Color color) {
    final x = box.right.roundToDouble() - 7;
    final y = box.top.roundToDouble() + 2;
    pixelRect(canvas, x, y, 5, 5, ink);
    pixelRect(canvas, x + 2, y + 1, 1, 3, color);
    pixelRect(canvas, x + 1, y + 2, 3, 1, color);
  }

  void drawCheckpoint(
    Canvas canvas,
    double x,
    double ground, {
    required bool active,
  }) {
    final y = ground - 24;
    final color = active ? const Color(0xffbde27c) : const Color(0xffd29654);
    pixelRect(canvas, x - 1, y, 3, 24, ink);
    pixelRect(canvas, x - 7, y, 16, 11, ink);
    pixelRect(canvas, x - 6, y + 1, 14, 9, const Color(0xff69442e));
    pixelSprite(
      canvas,
      const ['....X', '...X.', 'X.X..', '.X...'],
      {'X': color},
      x - 2,
      y + 3,
      scale: 1,
    );
  }

  void drawBoost(Canvas canvas, Rect box, int frame) {
    final y = box.top;
    pixelRect(canvas, box.left, y, box.width, 4, ink);
    pixelRect(
      canvas,
      box.left + 1,
      y,
      box.width - 2,
      1,
      const Color(0xfffbda82),
    );
    for (var x = box.left + 3; x < box.right - 2; x += 4) {
      pixelRect(
        canvas,
        x,
        y + 1,
        2,
        2,
        frame.isEven ? const Color(0xffbdb35b) : const Color(0xffdf9448),
      );
    }
  }

  void drawMilestone(Canvas canvas, double x, double ground, int frame) {
    final y = ground - 45;
    pixelRect(canvas, x - 2, y, 3, 45, ink);
    pixelRect(canvas, x - 1, y + 3, 1, 41, const Color(0xffd69258));
    pixelRect(canvas, x - 3, y - 2, 5, 4, const Color(0xffe7a65a));
    for (var row = 0; row < 12; row++) {
      final width = (14 - row ~/ 2 + (frame + row ~/ 3) % 3).toDouble();
      pixelRect(canvas, x + 1, y + 3 + row, width, 1, ink);
      pixelRect(
        canvas,
        x + 2,
        y + 3 + row,
        width - 2,
        1,
        row.isEven ? const Color(0xffffd481) : const Color(0xffedaf59),
      );
    }
    pixelSprite(
      canvas,
      const ['.BBB.', 'BBBBB', '.RRR.', '.BBB.'],
      const {'B': Color(0xffa25028), 'R': Color(0xffbd4032)},
      x + 4,
      y + 6,
      scale: 1,
    );
  }
}
