import 'dart:math' as math;
import 'dart:ui';

import 'adventure.dart';
import 'pixel_art.dart';

class AdventureArt {
  AdventureArt(this.atlas, {this.chef});

  final Image? chef;

  final Image atlas;
  final _paint = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;

  static const cream = Color(0xffffedc3);
  static const red = Color(0xffef6b55);
  static const green = Color(0xffabd477);
  static const dark = Color(0xff311f22);

  void _box(Canvas canvas, Rect box, Color color) {
    pixelRect(canvas, box.left, box.top, box.width, box.height, color);
  }

  void sign(Canvas canvas, String text, double x, double y, Color color) {
    final builder = ParagraphBuilder(
      ParagraphStyle(fontFamily: 'monospace', fontSize: 7, maxLines: 1),
    )..pushStyle(TextStyle(color: color));
    final paragraph = (builder..addText(text)).build()
      ..layout(const ParagraphConstraints(width: 350));
    final width = paragraph.longestLine.ceilToDouble();
    _box(canvas, Rect.fromLTWH(x - 3, y - 2, width + 6, 12), dark);
    pixelRect(canvas, x - 2, y - 2, width + 4, 1, color.withValues(alpha: .7));
    canvas.drawParagraph(paragraph, Offset(x, y));
  }

  void _frame(
    Canvas canvas,
    int row,
    int frame,
    Offset anchor, {
    required bool large,
    bool flip = false,
  }) {
    final width = large ? 48.0 : 24.0;
    final height = large ? 44.0 : 28.0;
    final target = Rect.fromLTWH(
      anchor.dx.roundToDouble() - width / 2,
      anchor.dy.roundToDouble() - height,
      width,
      height,
    );
    final source = Rect.fromLTWH(
      frame * 48,
      row * 44 + 44 - height,
      width,
      height,
    );
    canvas.save();
    if (flip) {
      canvas.translate(target.left + target.right, 0);
      canvas.scale(-1, 1);
    }
    canvas.drawImageRect(atlas, source, target, _paint);
    canvas.restore();
  }

  void enemy(
    Canvas canvas,
    FoodEnemy kind,
    Offset feet,
    double time, {
    required bool moving,
    required bool defeated,
    required bool flip,
  }) {
    final step = (time * (moving ? 9 : 3)).floor();
    final frame = defeated
        ? 4
        : moving
        ? step % 4
        : (step % 5 == 4 ? 2 : 0);
    _frame(canvas, 6 + kind.index, frame, feet, large: false, flip: flip);
  }

  void puzzle(Canvas canvas, SegmentPuzzle puzzle) {
    final color = puzzle.errorTime > 0
        ? red
        : puzzle.opened
        ? green
        : cream;
    sign(canvas, puzzle.kind.clue, puzzle.start + 35, 84, color);
    if (puzzle.required && !puzzle.opened) _gate(canvas, puzzle.door, color);
    if (puzzle.kind == PuzzleKind.pressure) {
      _box(canvas, puzzle.plate, puzzle.opened ? green : red);
      final box = puzzle.crate.shift(
        Offset(puzzle.crate.left.roundToDouble() - puzzle.crate.left, 0),
      );
      _box(canvas, box, dark);
      _box(canvas, box.deflate(2), const Color(0xffaa7149));
      pixelRect(canvas, box.left + 3, box.top + 3, 11, 2, cream);
      pixelRect(canvas, box.left + 7, box.top + 4, 3, 8, dark);
    }
    if (puzzle.kind == PuzzleKind.keyDoor && !puzzle.opened) {
      final key = puzzle.key;
      _box(canvas, Rect.fromLTWH(key.left + 1, key.top + 1, 7, 7), dark);
      _box(canvas, Rect.fromLTWH(key.left + 2, key.top + 2, 5, 5), cream);
      _box(canvas, Rect.fromLTWH(key.left + 4, key.top + 4, 2, 2), dark);
      _box(canvas, Rect.fromLTWH(key.left + 7, key.top + 4, 7, 2), cream);
      _box(canvas, Rect.fromLTWH(key.right - 3, key.top + 6, 2, 3), cream);
    }
    for (final (i, pad) in puzzle.pads.indexed) {
      _box(canvas, pad, dark);
      _box(canvas, pad.deflate(2), const Color(0xffba7651));
      _box(
        canvas,
        Rect.fromLTWH(pad.left + 2, pad.top + 2, pad.width - 4, 2),
        color,
      );
      if (puzzle.kind == PuzzleKind.sequence) {
        final digit = SegmentPuzzle.order[i];
        sign(
          canvas,
          '$digit',
          pad.left + 8,
          pad.top + 5,
          digit <= puzzle.sequenceStep ? green : color,
        );
      } else {
        final secret = puzzle.kind == PuzzleKind.secret;
        const arrow = ['..X..', '.XXX.', 'XXXXX', '..X..', '..X..'];
        const crack = ['X....', '.X...', '..XX.', '..X..', '...XX'];
        pixelSprite(
          canvas,
          secret ? crack : arrow,
          {'X': dark},
          pad.center.dx - 3,
          pad.top + 7,
          scale: 1,
        );
      }
    }
    if (puzzle.kind == PuzzleKind.keyDoor) {
      final ledge = puzzle.solids.last;
      if (ledge.width == 55) _ledge(canvas, ledge, const Color(0xffd0955e));
    }
    if (puzzle.kind == PuzzleKind.timed && puzzle.timer > 0) {
      _ledge(canvas, puzzle.timedLedge, puzzle.timer > 1 ? green : red);
    }
    if (!puzzle.required &&
        (puzzle.opened || puzzle.timer > 0) &&
        !puzzle.claimed) {
      if (puzzle.kind == PuzzleKind.secret) {
        _box(canvas, Rect.fromLTWH(puzzle.start + 166, 125, 42, 44), dark);
        _box(
          canvas,
          Rect.fromLTWH(puzzle.start + 169, 128, 36, 39),
          const Color(0xff634338),
        );
      }
      prize(
        canvas,
        puzzle.reward,
        puzzle.kind == PuzzleKind.timed ? red : green,
      );
    }
  }

  void prize(Canvas canvas, Rect rect, Color color) {
    const heart = ['.XX.XX.', 'XXXXXXX', '.XXXXX.', '..XXX..', '...X...'];
    pixelSprite(
      canvas,
      heart,
      {'X': color},
      rect.left + 1,
      rect.top + 2,
      scale: 2,
    );
  }

  void _ledge(Canvas canvas, Rect rect, Color color) {
    _box(canvas, rect, dark);
    _box(
      canvas,
      Rect.fromLTWH(rect.left + 1, rect.top, rect.width - 2, 2),
      color,
    );
    for (var x = rect.left + 4; x < rect.right - 3; x += 7) {
      pixelRect(canvas, x, rect.top + 3, 3, 3, color);
    }
  }

  void _gate(Canvas canvas, Rect box, Color color) {
    final gate = Rect.fromLTRB(box.left, 0, box.right, box.bottom);
    _box(canvas, gate, dark);
    _box(canvas, Rect.fromLTWH(gate.left + 3, 0, 2, gate.height), color);
    _box(canvas, Rect.fromLTWH(gate.right - 4, 0, 1, gate.height), color);
    for (var y = 16.0; y < 181; y += 18) {
      _box(canvas, Rect.fromLTWH(gate.left + 2, y, gate.width - 4, 2), color);
    }
  }

  void arena(Canvas canvas, ArenaBoss boss, double clock, bool reducedMotion) {
    for (final gate in boss.solids) {
      _gate(canvas, gate, boss.world.tint);
    }
    if (boss.cleared && boss.elapsed > 1.6) return;
    for (final warning in boss.warnings) {
      final tint = red.withValues(
        alpha: reducedMotion || (clock * 8).floor().isEven ? .42 : .22,
      );
      _box(canvas, warning, tint);
      pixelRect(
        canvas,
        warning.left,
        warning.bottom - 2,
        warning.width,
        1,
        red,
      );
    }
    for (final zone in boss.hazards) {
      _box(canvas, zone, dark);
      _box(canvas, zone.deflate(2), boss.world.tint);
      for (var x = zone.left + 3; x < zone.right - 3; x += 5) {
        pixelRect(canvas, x, zone.top + 3, 2, 3, cream);
      }
    }
    final frame = switch (boss.phase) {
      BossPhase.waiting ||
      BossPhase.intro => reducedMotion ? 0 : (clock * 4).floor() % 2,
      BossPhase.warning => 2,
      BossPhase.attack => 3,
      BossPhase.exposed => 4,
      BossPhase.hurt => 5,
      BossPhase.defeated => boss.elapsed < .24 ? 6 : 7,
    };
    if (boss.isChef && chef != null) {
      canvas.drawImageRect(
        chef!,
        Rect.fromLTWH(frame * 48.0, 0, 48, 48),
        Rect.fromLTWH(boss.bodyX.roundToDouble() - 24, 135, 48, 48),
        _paint,
      );
    } else {
      _frame(
        canvas,
        boss.world.index,
        frame,
        Offset(boss.center, adventureFloor),
        large: true,
      );
    }
    if (boss.phase == BossPhase.exposed) {
      const arrow = ['X...X', '.X.X.', '..X..'];
      pixelSprite(canvas, arrow, {'X': green}, boss.center - 4, 128);
    }
  }

  void health(Canvas canvas, ArenaBoss boss) {
    sign(canvas, boss.name, 14, 9, boss.world.tint);
    if (boss.isChef && boss.active) {
      sign(canvas, boss.chefStage, 120, 9, boss.world.tint);
    }
    const x = 14.0;
    const y = 25.0;
    _box(canvas, const Rect.fromLTWH(12, 23, 95, 10), dark);
    for (var i = 0; i < boss.maxHealth; i++) {
      final width = (89 / boss.maxHealth).floorToDouble();
      final filled = i < boss.health;
      _box(
        canvas,
        Rect.fromLTWH(x + i * (width + 1), y, math.max(1, width - 1), 6),
        filled ? boss.world.tint : const Color(0xff5d423e),
      );
    }
    final text = switch (boss.phase) {
      BossPhase.intro => 'Prepárate',
      BossPhase.warning => boss.instruction,
      BossPhase.attack => 'Esquiva',
      BossPhase.exposed => '¡Pisa desde arriba!',
      BossPhase.hurt => 'Golpe acertado',
      BossPhase.defeated => 'Fragmento recuperado  /  Salida abierta',
      BossPhase.waiting => '',
    };
    if (text.isNotEmpty) sign(canvas, text, 14, 37, cream);
  }
}
