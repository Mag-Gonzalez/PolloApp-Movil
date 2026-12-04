import 'dart:ui';

import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:crav_chicken_mobile/game/game_chapter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'adventure_controls.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('debug forest', () async {
    final game = CravGame(chapter: GameChapter.forest);
    await game.onLoad();
    final pilot = AdventureControls();
    final state = game.hud.value;
    game.hud.value = (score: state.score, sauces: state.sauces, lives: 99);
    var lives = game.hud.value.lives;
    var lastX = 0.0;
    for (var i = 0; i < 120 * 230 && game.hud.value.lives > 0; i++) {
      final before = game.debugPlayer;
      pilot.step(game);
      if (game.hud.value.lives != lives) {
        lives = game.hud.value.lives;
        String near(Iterable<Rect> rects) => rects
            .where((r) => (r.left - before.left).abs() < 90)
            .map(
              (r) =>
                  '${r.left.toStringAsFixed(0)},${r.top.toStringAsFixed(0)}'
                  ' ${r.width.toStringAsFixed(0)}x${r.height.toStringAsFixed(0)}',
            )
            .join(' | ');
        // ignore: avoid_print
        print(
          'GOLPE t=${(i / 120).toStringAsFixed(2)} '
          'x=${before.left.toStringAsFixed(1)} y=${before.top.toStringAsFixed(1)} '
          'boss=${game.debugArena?.phase} '
          'enem=[${near(game.debugPeppers)}] '
          'proj=[${near(game.debugProjectiles)}] '
          'trap=[${near(game.debugRisingTrapHazards)}] '
          'warn=[${near(game.debugRisingTrapWarnings)}]',
        );
      }
      if (i % 240 == 0 && game.debugPlayer.left > lastX + 40) {
        lastX = game.debugPlayer.left;
        final p = game.debugPlayer;
        final near = game.debugMovingPlatforms
            .where((r) => (r.left - p.left).abs() < 120)
            .map(
              (r) =>
                  '${r.left.toStringAsFixed(0)},${r.top.toStringAsFixed(0)}',
            )
            .join(' ');
        // ignore: avoid_print
        print(
          't=${(i / 120).toStringAsFixed(1)} x=${p.left.toStringAsFixed(1)} '
          'y=${p.top.toStringAsFixed(1)} g=${game.debugGrounded} '
          'vy=${game.debugVelocity.dy.toStringAsFixed(0)} '
          'vx=${game.debugVelocity.dx.toStringAsFixed(0)} '
          'vidas=${game.hud.value.lives} plat=[$near]',
        );
      }
    }
    // ignore: avoid_print
    print(
      'FIN complete=${game.chapterComplete} lives=${game.hud.value.lives} '
      'x=${game.debugPlayer.left.toStringAsFixed(1)} '
      'boss=${game.debugArena?.phase} t=${game.elapsedSeconds}',
    );
  });
}
