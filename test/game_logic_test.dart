import 'dart:ui' show Rect;

import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'una caja abierta entrega una sola salsa aunque el pollo reaparezca',
    () async {
      final game = CravGame();
      await game.onLoad();
      _move(game, seconds: .36, right: true);
      _move(game, seconds: .15);
      expect(game.debugPlayer.left, inInclusiveRange(66, 80));
      game.jump();
      _move(game, seconds: .48);
      _move(game, seconds: .25, left: true);
      _move(game, seconds: .15);
      expect(game.hud.value.sauces, 1);
      expect(game.hud.value.score, 100);

      game.right = true;
      for (var i = 0; i < 240 && game.hud.value.lives == 3; i++) {
        game.update(1 / 120);
      }
      game.right = false;
      _move(game, seconds: .36);
      expect(game.hud.value.lives, 2);
      expect(game.debugPlayer.left, lessThan(55));
      _move(game, seconds: .36, right: true);
      _move(game, seconds: .15);
      game.jump();
      _move(game, seconds: .48);
      _move(game, seconds: .25, left: true);
      expect(game.hud.value.sauces, 1);
      expect(game.hud.value.score, 100);
    },
  );

  test(
    'el paso fijo coincide a 30 y 120 FPS y soltar reduce la altura',
    () async {
      final positions = <Rect>[];
      final shortJumps = <double>[];
      final fullJumps = <double>[];
      for (final fps in [30, 120]) {
        final game = CravGame();
        game.right = true;
        for (var i = 0; i < fps ~/ 3; i++) {
          game.update(1 / fps);
        }
        positions.add(game.debugPlayer);
        for (final short in [true, false]) {
          game.restart();
          game.jump();
          var highest = game.debugPlayer.top;
          for (var i = 0; i < fps; i++) {
            if (short && i == fps ~/ 15) game.releaseJump();
            game.update(1 / fps);
            highest = game.debugPlayer.top < highest
                ? game.debugPlayer.top
                : highest;
          }
          (short ? shortJumps : fullJumps).add(highest);
          expect(game.debugGrounded, isTrue);
        }
      }
      expect(positions.first.left, closeTo(positions.last.left, 1e-8));
      expect(shortJumps.first - fullJumps.first, greaterThan(35));
      expect(fullJumps.first, closeTo(fullJumps.last, 1));
      expect(shortJumps.first, closeTo(shortJumps.last, 1));
    },
  );
}

void _move(
  CravGame game, {
  required double seconds,
  bool right = false,
  bool left = false,
}) {
  game.right = right;
  game.left = left;
  for (var i = 0; i < (seconds * 120).round(); i++) {
    game.update(1 / 120);
  }
  game.right = game.left = false;
}
