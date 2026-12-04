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
  WorldArt(
    this.backdrop,
    this.crumb,
    this.objects, {
    this.bark,
    this.forest = false,
    this.kitchen = false,
  });

  final Image backdrop;
  final Image crumb;
  final Image objects;

  /// Textura de corteza para el capítulo del jardín carnívoro.
  final Image? bark;
  final bool forest;
  final bool kitchen;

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
    if (kitchen) {
      _drawKitchen(canvas, viewport, camera, time);
      return;
    }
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

  static const _steelDark = Color(0xff303544);
  static const _steelLight = Color(0xff9c9b9a);
  static const _copper = Color(0xff99604d);
  static const _fire = Color(0xffffb45f);

  void _steel(Canvas canvas, Rect box) {
    pixelRect(canvas, box.left, box.top, box.width, box.height, ink);
    if (box.height <= 4) return;
    pixelRect(
      canvas,
      box.left + 1,
      box.top + 2,
      box.width - 2,
      box.height - 4,
      _steelDark,
    );
    pixelRect(canvas, box.left + 1, box.top, box.width - 2, 2, _steelLight);
    for (var x = box.left + 4; x < box.right - 3; x += 20) {
      pixelRect(canvas, x, box.top + 4, 2, 2, _copper);
      if (box.height >= 18) {
        pixelRect(canvas, x + 8, box.top + 10, 2, box.height - 14, ink);
      }
    }
  }

  void _drawKitchen(Canvas canvas, Rect viewport, double camera, double time) {
    const wall = Color(0xff241f2a);
    const brick = Color(0xff372a31);
    pixelRect(canvas, 0, 0, viewport.width, viewport.height, wall);
    for (var y = 22.0; y < 200; y += 17) {
      for (
        var x = -((camera * .16 + y * 8) % 38);
        x < viewport.width;
        x += 38
      ) {
        pixelRect(canvas, x, y, 36, 15, brick);
      }
    }
    for (final y in [22.0, 48.0]) {
      pixelRect(canvas, 0, y, viewport.width, 9, ink);
      pixelRect(canvas, 0, y + 1, viewport.width, 3, _copper);
    }
    for (var x = -((camera * .36) % 132); x < viewport.width; x += 132) {
      pixelRect(canvas, x + 34, 27, 12, 100, ink);
      pixelRect(canvas, x + 36, 27, 4, 100, _copper);
      pixelRect(canvas, x + 5, 101, 78, 83, ink);
      pixelRect(canvas, x + 8, 104, 72, 80, _steelDark);
      pixelRect(canvas, x + 12, 110, 64, 3, _copper);
      pixelRect(canvas, x + 16, 123, 56, 46, const Color(0xff652c32));
      pixelRect(canvas, x + 20, 129, 48, 34, const Color(0xffb34434));
      for (var dx = 22.0; dx < 67; dx += 5) {
        final h = 8 + (math.sin(time * 5 + dx + x * .01) * 5).roundToDouble();
        pixelRect(canvas, x + dx, 161 - h, 4, h, _fire);
      }
      for (var dx = 18.0; dx < 72; dx += 11) {
        pixelRect(canvas, x + dx, 123, 3, 46, ink);
      }
      pixelRect(canvas, x + 21, 175, 46, 3, _copper);
    }
  }

  void drawPress(
    Canvas canvas,
    Rect zone, {
    required bool active,
    required bool warning,
  }) {
    final top = active ? zone.bottom - 24 : zone.top + 15;
    pixelRect(
      canvas,
      zone.center.dx - 5,
      zone.top,
      10,
      top - zone.top,
      _steelLight,
    );
    _steel(canvas, Rect.fromLTWH(zone.left, top, zone.width, 23));
    for (var x = zone.left + 2; x < zone.right - 2; x += 6) {
      pixelRect(canvas, x, top + 18, 3, 5, warning ? _fire : _copper);
      if (warning) pixelRect(canvas, x, zone.bottom - 3, 3, 3, _fire);
    }
  }

  void drawCage(Canvas canvas, double x, double floor, {required bool open}) {
    pixelRect(canvas, x - 13, floor - 28, 26, 28, ink);
    pixelRect(canvas, x - 11, floor - 25, 22, 23, _steelDark);
    pixelRect(canvas, x - 13, floor - 28, 26, 2, _copper);
    if (open) {
      pixelRect(canvas, x + 11, floor - 25, 9, 2, _steelLight);
      pixelRect(canvas, x + 18, floor - 25, 2, 22, _steelLight);
      pixelRect(canvas, x + 11, floor - 5, 9, 2, _steelLight);
    }
  }

  void drawCageBars(Canvas canvas, double x, double floor) {
    for (var dx = -10.0; dx <= 10; dx += 5) {
      pixelRect(canvas, x + dx, floor - 25, 1, 23, _steelLight);
    }
    pixelRect(canvas, x - 2, floor - 14, 4, 4, _fire);
  }

  Picture bakeSegment(SegmentPlan plan, int index) {
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    final textureOffset = 16 + (index % 3) * SegmentPlan.width;
    for (final floor in plan.ground) {
      _drawCrumb(canvas, floor, sourceX: textureOffset);
    }
    for (final ledge in plan.ledges) {
      if (plan.dynamicBossPlatforms) continue;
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
    for (final roof in plan.tunnelRoofs) {
      _drawTunnelRoof(canvas, roof, sourceX: textureOffset);
    }
    return recorder.endRecording();
  }

  void _drawTunnelRoof(Canvas canvas, Rect roof, {double sourceX = 0}) {
    _drawCrumb(canvas, roof, sourceX: sourceX);
    if (kitchen) return;
    if (forest) {
      pixelRect(
        canvas,
        roof.left,
        roof.top,
        roof.width,
        2,
        const Color(0xff5c8f3e),
      );
      pixelRect(canvas, roof.left, roof.bottom - 3, roof.width, 3, ink);
      for (var x = roof.left + 8; x < roof.right - 6; x += 18) {
        pixelRect(
          canvas,
          x,
          roof.bottom - 6,
          2,
          4 + (x.toInt() % 5).toDouble(),
          const Color(0xff3f6b2e),
        );
        pixelRect(
          canvas,
          x - 1,
          roof.bottom - 4,
          4,
          2,
          const Color(0xff71a24a),
        );
      }
      return;
    }
    pixelRect(
      canvas,
      roof.left,
      roof.top,
      roof.width,
      2,
      const Color(0xffffd181),
    );
    pixelRect(canvas, roof.left, roof.bottom - 3, roof.width, 3, ink);
    pixelRect(
      canvas,
      roof.left + 2,
      roof.bottom - 4,
      roof.width - 4,
      1,
      const Color(0xff9f5934),
    );
    for (var x = roof.left + 12; x < roof.right - 8; x += 24) {
      pixelRect(canvas, x, roof.bottom - 7, 5, 2, const Color(0xffd78741));
    }
  }

  void drawArenaPlatform(
    Canvas canvas,
    Rect platform,
    Color tint, {
    bool warning = false,
  }) {
    final bread = warning ? const Color(0xffffd477) : const Color(0xffd78741);
    pixelRect(
      canvas,
      platform.left,
      platform.top,
      platform.width,
      platform.height,
      ink,
    );
    pixelRect(
      canvas,
      platform.left + 2,
      platform.top + 1,
      platform.width - 4,
      2,
      bread,
    );
    pixelRect(
      canvas,
      platform.left + 5,
      platform.top + 4,
      platform.width - 10,
      platform.height - 5,
      tint,
    );
    for (var x = platform.left + 8; x < platform.right - 7; x += 12) {
      pixelRect(canvas, x, platform.top + 2, 2, 1, const Color(0xffffdfa0));
    }
  }

  void drawCannon(
    Canvas canvas,
    Rect cannon, {
    required int direction,
    required bool warning,
  }) {
    if (forest) {
      final mouth = warning ? const Color(0xffffd477) : const Color(0xffb45a6e);
      final stem = warning ? const Color(0xffa7d96a) : const Color(0xff5c8f3e);
      pixelRect(
        canvas,
        cannon.left,
        cannon.top + 5,
        cannon.width,
        cannon.height - 5,
        ink,
      );
      pixelRect(
        canvas,
        cannon.left + 2,
        cannon.top + 7,
        cannon.width - 4,
        cannon.height - 9,
        stem,
      );
      pixelRect(
        canvas,
        direction > 0 ? cannon.right - 5 : cannon.left + 1,
        cannon.top + 4,
        4,
        10,
        ink,
      );
      pixelRect(
        canvas,
        direction > 0 ? cannon.right - 6 : cannon.left + 2,
        cannon.top + 6,
        3,
        6,
        mouth,
      );
      if (warning) {
        pixelRect(canvas, cannon.center.dx - 2, cannon.top - 4, 4, 2, mouth);
      }
      return;
    }
    final metal = warning ? const Color(0xffffd477) : const Color(0xff8e7890);
    pixelRect(
      canvas,
      cannon.left,
      cannon.top + 5,
      cannon.width,
      cannon.height - 5,
      ink,
    );
    pixelRect(
      canvas,
      cannon.left + 2,
      cannon.top + 7,
      cannon.width - 4,
      cannon.height - 9,
      metal,
    );
    pixelRect(
      canvas,
      direction > 0 ? cannon.right - 5 : cannon.left + 1,
      cannon.top + 4,
      4,
      10,
      ink,
    );
    pixelRect(
      canvas,
      cannon.left + 4,
      cannon.bottom - 3,
      cannon.width - 8,
      3,
      const Color(0xffd78741),
    );
    if (warning) {
      pixelRect(canvas, cannon.center.dx - 2, cannon.top - 4, 4, 2, metal);
    }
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

  void drawMovingPlatform(
    Canvas canvas,
    Rect box,
    Color color, {
    bool active = true,
  }) {
    final shade = active ? color : color.withValues(alpha: .38);
    pixelRect(canvas, box.left, box.top, box.width, box.height, ink);
    pixelRect(canvas, box.left + 2, box.top + 1, box.width - 4, 2, shade);
    for (var x = box.left + 4; x < box.right - 3; x += 8) {
      pixelRect(canvas, x, box.top + 4, 3, 2, shade);
    }
  }

  void drawRisingTrap(Canvas canvas, Rect box, {required bool warning}) {
    final color = warning ? const Color(0xffffd477) : const Color(0xff8fc35b);
    if (warning) {
      pixelRect(canvas, box.left, SegmentPlan.floor - 3, box.width, 2, color);
      return;
    }
    pixelRect(
      canvas,
      box.left + box.width / 2 - 3,
      box.top + 9,
      6,
      box.height - 9,
      ink,
    );
    for (var x = box.left; x < box.right; x += 8) {
      pixelRect(canvas, x + 2, box.top, 4, 10, color);
      pixelRect(canvas, x, box.top + 7, 8, 3, ink);
    }
  }

  void drawHazardVolume(Canvas canvas, Rect box, double time) {
    if (forest) {
      pixelRect(
        canvas,
        box.left,
        box.top,
        box.width,
        box.height,
        const Color(0xff3f5b32).withValues(alpha: .92),
      );
      pixelRect(
        canvas,
        box.left,
        box.top,
        box.width,
        3,
        const Color(0xff7fb257),
      );
      for (var x = box.left + (time * 14) % 22; x < box.right; x += 22) {
        final bubble = 2 + (x.toInt() % 3).toDouble();
        pixelRect(
          canvas,
          x,
          box.top + 3 + (bubble * 2),
          bubble,
          bubble,
          const Color(0xffa7d96a),
        );
        pixelRect(canvas, x + 7, box.top + 9, 3, 2, const Color(0xff8a6bb8));
      }
      return;
    }
    pixelRect(
      canvas,
      box.left,
      box.top,
      box.width,
      box.height,
      const Color(0xffa93c35).withValues(alpha: .9),
    );
    for (var x = box.left + (time * 18) % 12; x < box.right; x += 18) {
      pixelRect(canvas, x, box.top, 8, 2, const Color(0xffffb252));
      pixelRect(canvas, x + 5, box.top + 7, 5, 2, const Color(0xffed6b44));
    }
  }

  void drawProjectile(Canvas canvas, Rect box) {
    pixelRect(canvas, box.left + 1, box.top, 5, 7, const Color(0xffe6d676));
    pixelRect(canvas, box.left, box.top + 2, 7, 3, const Color(0xff568945));
    pixelRect(canvas, box.left + 2, box.top + 2, 2, 2, const Color(0xfff9f0b5));
  }

  void drawSpring(Canvas canvas, Rect box, double time) {
    pixelRect(canvas, box.left, box.top + 5, box.width, box.height - 5, ink);
    pixelRect(
      canvas,
      box.left + 2,
      box.top + (math.sin(time * 10).abs() * 2),
      box.width - 4,
      3,
      const Color(0xffffc452),
    );
    for (var x = box.left + 3; x < box.right - 2; x += 5) {
      pixelRect(canvas, x, box.top + 3, 2, 3, const Color(0xffd96545));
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

  Picture bakeTerrain(List<Rect> platforms, Rect? landmark, List<Rect> bricks) {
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
      if (landmark != null && ledge == landmark) {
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
    if (kitchen) {
      _steel(canvas, box);
      return;
    }
    final texture = bark;
    if (texture != null) {
      final tileWidth = texture.width.toDouble();
      final tileHeight = texture.height.toDouble();
      final phase = sourceX % tileWidth;
      for (var y = box.top; y < box.bottom; y += tileHeight) {
        final rowHeight = math.min(tileHeight, box.bottom - y);
        for (var x = box.left - phase; x < box.right; x += tileWidth) {
          final startX = math.max(x, box.left);
          final endX = math.min(x + tileWidth, box.right);
          if (endX <= startX) continue;
          canvas.drawImageRect(
            texture,
            Rect.fromLTWH(startX - x, 0, endX - startX, rowHeight),
            Rect.fromLTWH(startX, y, endX - startX, rowHeight),
            _pixelPaint,
          );
        }
      }
      return;
    }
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
    if (kitchen) return;
    final left = box.left;
    final top = box.top;
    if (forest) {
      pixelRect(canvas, left, top, box.width, 2, const Color(0xff4f7a34));
      pixelRect(canvas, left, top + 2, box.width, 1, const Color(0xff79a94d));
      for (var x = left + 4; x < box.right - 2; x += 14) {
        pixelRect(
          canvas,
          x,
          top + 2,
          1,
          3 + (x.toInt() % 4).toDouble(),
          const Color(0xff3f6b2e),
        );
      }
      pixelRect(canvas, box.right - 1, top + 1, 1, box.height - 1, ink);
      if (!attached) {
        pixelRect(canvas, left, box.bottom - 2, box.width, 2, ink);
      }
      return;
    }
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
