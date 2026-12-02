import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'pixel_art.dart';

typedef GameHud = ({int score, int sauces, int lives, bool won});

class CravGame extends FlameGame {
  static const sceneWidth = 384.0;
  static const sceneHeight = 216.0;
  static const _worldWidth = 896.0;
  static const _floor = 183.0;
  static const _playerWidth = 20.0;
  static const _playerHeight = 36.0;

  final hud = ValueNotifier<GameHud>((
    score: 0,
    sauces: 0,
    lives: 3,
    won: false,
  ));
  final keys = <LogicalKeyboardKey>{};
  bool left = false;
  bool right = false;
  bool reducedMotion = false;
  bool _jumpQueued = false;

  final _platforms = const [
    Rect.fromLTWH(0, _floor, _worldWidth, 33),
    Rect.fromLTWH(182, 151, 63, 32),
    Rect.fromLTWH(341, 132, 54, 15),
    Rect.fromLTWH(488, 155, 73, 28),
    Rect.fromLTWH(625, 123, 58, 15),
    Rect.fromLTWH(743, 154, 45, 29),
  ];
  final _blocks = [
    for (final x in [65.0, 85.0, 133.0, 285.0, 431.0, 591.0, 705.0])
      _SauceBlock(Rect.fromLTWH(x, 110, 18, 18)),
    _SauceBlock(const Rect.fromLTWH(209, 78, 18, 18)),
  ];
  final _peppers = [
    _Pepper(113, 151),
    _Pepper(252, 330),
    _Pepper(571, 640),
    _Pepper(789, 853),
  ];

  late final Image _sky;
  late final Image _crust;
  final _pixelPaint = Paint()..filterQuality = FilterQuality.none;
  double _x = 27;
  double _y = _floor - _playerHeight;
  double _vy = 0;
  double _knockback = 0;
  double _immunity = 0;
  double _walkTime = 0;
  bool _grounded = true;
  bool _facingRight = true;
  bool _walking = false;

  Iterable<Rect> get _solids sync* {
    yield* _platforms;
    for (final block in _blocks) {
      yield block.rect;
    }
  }

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    images.prefix = 'assets/game/';
    _sky = await images.load('atardecer.png');
    _crust = await images.load('corteza.png');
  }

  void jump() => _jumpQueued = true;

  void clearInput() {
    keys.clear();
    left = right = _jumpQueued = false;
  }

  void restart() {
    _x = 27;
    _y = _floor - _playerHeight;
    _vy = _knockback = _immunity = _walkTime = 0;
    _grounded = _facingRight = true;
    _walking = false;
    clearInput();
    for (final block in _blocks) {
      block.used = block.collected = false;
      block.rise = 0;
    }
    for (final pepper in _peppers) {
      pepper.reset();
    }
    hud.value = (score: 0, sauces: 0, lives: 3, won: false);
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (hud.value.lives == 0 || hud.value.won) return;
    var remaining = math.min(dt, 0.05);
    while (remaining > 0 && hud.value.lives > 0 && !hud.value.won) {
      final step = math.min(remaining, 1 / 120);
      _step(step);
      remaining -= step;
    }
  }

  Rect get _player => Rect.fromLTWH(_x, _y, _playerWidth, _playerHeight);

  void _step(double dt) {
    final movingLeft =
        left ||
        keys.contains(LogicalKeyboardKey.arrowLeft) ||
        keys.contains(LogicalKeyboardKey.keyA);
    final movingRight =
        right ||
        keys.contains(LogicalKeyboardKey.arrowRight) ||
        keys.contains(LogicalKeyboardKey.keyD);
    final direction = (movingRight ? 1 : 0) - (movingLeft ? 1 : 0);
    _walking = direction != 0;
    if (_walking) {
      _facingRight = direction > 0;
      _walkTime += dt;
    }
    if (_jumpQueued && _grounded) _vy = -330;
    _jumpQueued = false;
    _immunity = math.max(0, _immunity - dt);
    final dx = (_knockback != 0 ? _knockback : direction * 107) * dt;
    _knockback = _knockback.abs() < 5 ? 0 : _knockback * math.pow(0.012, dt);
    _x = (_x + dx).clamp(0, _worldWidth - _playerWidth);
    for (final solid in _solids) {
      if (_player.overlaps(solid)) {
        _x = dx > 0 ? solid.left - _playerWidth : solid.right;
      }
    }

    _vy += 675 * dt;
    _y += _vy * dt;
    _grounded = false;
    for (final solid in _solids) {
      if (!_player.overlaps(solid)) continue;
      if (_vy > 0) {
        _y = solid.top - _playerHeight;
        _grounded = true;
      } else {
        _y = solid.bottom;
        for (final block in _blocks) {
          if (block.rect == solid && !block.used) {
            block.used = true;
            break;
          }
        }
      }
      _vy = 0;
      break;
    }

    for (final block in _blocks) {
      if (!block.used || block.collected) continue;
      block.rise = math.min(1, block.rise + dt * 4);
      if (block.rise == 1 && _player.overlaps(block.sauce)) {
        block.collected = true;
        final state = hud.value;
        hud.value = (
          score: state.score + 100,
          sauces: state.sauces + 1,
          lives: state.lives,
          won: false,
        );
      }
    }

    for (final pepper in _peppers) {
      pepper.update(dt);
      if (_immunity > 0 || !_player.deflate(2).overlaps(pepper.rect)) continue;
      final state = hud.value;
      hud.value = (
        score: state.score,
        sauces: state.sauces,
        lives: state.lives - 1,
        won: false,
      );
      _immunity = 1.25;
      _knockback = _player.center.dx < pepper.rect.center.dx ? -175 : 175;
      _vy = -155;
    }

    if (_x >= 868 && hud.value.lives > 0) {
      final state = hud.value;
      hud.value = (
        score: state.score,
        sauces: state.sauces,
        lives: state.lives,
        won: true,
      );
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    canvas.save();
    canvas.scale(size.x / sceneWidth, size.y / sceneHeight);
    canvas.clipRect(const Rect.fromLTWH(0, 0, sceneWidth, sceneHeight));
    canvas.drawImage(_sky, Offset.zero, _pixelPaint);
    final cameraX = (_x - 145)
        .clamp(0, _worldWidth - sceneWidth)
        .roundToDouble();
    canvas.translate(-cameraX, 0);
    for (final platform in _platforms) {
      if (platform.right < cameraX || platform.left > cameraX + sceneWidth) {
        continue;
      }
      canvas.save();
      canvas.clipRect(platform);
      for (var y = platform.top; y < platform.bottom; y += _crust.height) {
        for (var x = platform.left; x < platform.right; x += _crust.width) {
          canvas.drawImage(_crust, Offset(x, y), _pixelPaint);
        }
      }
      canvas.restore();
    }
    for (final block in _blocks) {
      if (block.used && !block.collected) {
        pixelSprite(
          canvas,
          sauce,
          saucePalette,
          block.sauce.left,
          block.sauce.top.roundToDouble(),
        );
      }
      drawBlock(canvas, block.rect, used: block.used);
    }
    for (final pepperEnemy in _peppers) {
      pixelSprite(
        canvas,
        pepper,
        pepperPalette,
        pepperEnemy.x.roundToDouble(),
        _floor - 18,
        flip: pepperEnemy.direction < 0,
      );
    }
    pixelRect(canvas, 877, 139, 3, 44, ink);
    pixelRect(canvas, 880, 140, 14, 10, const Color(0xfff6b952));
    pixelRect(canvas, 883, 143, 7, 4, const Color(0xffb4372d));

    final x = _x.roundToDouble() - 2;
    final y = _y.roundToDouble();
    final visible =
        reducedMotion || _immunity == 0 || (_immunity * 12).floor().isEven;
    if (visible) {
      pixelSprite(canvas, chicken, chickenPalette, x, y, flip: !_facingRight);
      final stride = !reducedMotion && _walking && _grounded
          ? ((_walkTime * 10).floor().isEven ? 2.0 : -2.0)
          : 0.0;
      pixelRect(canvas, x + 8 + stride, y + 29, 2, 5, ink);
      pixelRect(canvas, x + 15 - stride, y + 29, 2, 5, ink);
      pixelRect(canvas, x + 8 + stride, y + 34, 4, 2, ink);
      pixelRect(canvas, x + 15 - stride, y + 34, 4, 2, ink);
    }
    canvas.restore();
  }
}

class _SauceBlock {
  _SauceBlock(this.rect);

  final Rect rect;
  bool used = false;
  bool collected = false;
  double rise = 0;

  Rect get sauce {
    final lift = math.sin(math.pi * rise);
    return Rect.fromLTWH(
      (rect.left + 3 - 21 * rise).roundToDouble(),
      rect.top + 12 * rise - 26 * lift,
      12,
      18,
    );
  }
}

class _Pepper {
  _Pepper(this.start, this.end) : x = start;

  final double start;
  final double end;
  double x;
  int direction = 1;

  Rect get rect => Rect.fromLTWH(x, CravGame._floor - 18, 20, 18);

  void update(double dt) {
    x = (x + direction * 32 * dt).clamp(start, end);
    if (x == end) direction = -1;
    if (x == start) direction = 1;
  }

  void reset() {
    x = start;
    direction = 1;
  }
}
