import 'package:flutter_test/flutter_test.dart';

import 'package:crav_chicken_mobile/game/crav_game.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('solo derecha', () async {
    final game = CravGame();
    await game.onLoad();
    game.right = true;
    var lives = game.hud.value.lives;
    for (var i = 0; i < 120 * 6; i++) {
      game.update(1 / 120);
      if (i % 12 == 0) {
        // ignore: avoid_print
        print(
          't=${(i / 120).toStringAsFixed(1)} x=${game.debugPlayer.left.toStringAsFixed(1)} '
          'y=${game.debugPlayer.top.toStringAsFixed(1)} vidas=${game.hud.value.lives} '
          'clip=${game.debugPlayerClip}',
        );
      }
      if (game.hud.value.lives != lives) {
        lives = game.hud.value.lives;
        // ignore: avoid_print
        print(
          '  GOLPE t=${(i / 120).toStringAsFixed(2)} x=${game.debugPlayer.left.toStringAsFixed(1)}',
        );
      }
    }
  });
}
