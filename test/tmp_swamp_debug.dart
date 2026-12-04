import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:crav_chicken_mobile/game/game_chapter.dart';
import 'package:flutter_test/flutter_test.dart';

import 'adventure_controls.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('debug segment 4 edge', () async {
    final game = CravGame(chapter: GameChapter.forest);
    await game.onLoad();
    game.debugStartAtSegment(4);
    final pilot = AdventureControls();
    for (var i = 0; i < 120 * 8 && game.hud.value.lives > 0; i++) {
      final p0 = game.debugPlayer;
      final v0 = game.debugVelocity;
      final g0 = game.debugGrounded;
      pilot.step(game);
      final p1 = game.debugPlayer;
      if (p0.left > 2000 && p0.left < 2120) {
        final solids = game.debugSolids
            .where(
              (r) =>
                  r.right > p0.left - 20 &&
                  r.left < p0.right + 20 &&
                  r.top < p0.bottom &&
                  r.bottom > p0.top - 20,
            )
            .map((r) => '${r.left.toStringAsFixed(0)},${r.top.toStringAsFixed(0)},${r.width.toStringAsFixed(0)}x${r.height.toStringAsFixed(0)}')
            .join(' ');
        // ignore: avoid_print
        print(
          't=${(i / 120).toStringAsFixed(3)} '
          'p0=(${p0.left.toStringAsFixed(1)},${p0.top.toStringAsFixed(1)}) '
          'v0=(${v0.dx.toStringAsFixed(0)},${v0.dy.toStringAsFixed(0)}) g0=$g0 '
          'p1=(${p1.left.toStringAsFixed(1)},${p1.top.toStringAsFixed(1)}) '
          'v1=(${game.debugVelocity.dx.toStringAsFixed(0)},${game.debugVelocity.dy.toStringAsFixed(0)}) '
          'g1=${game.debugGrounded} lives=${game.hud.value.lives} solids=[$solids]',
        );
      }
      if (p1.left < p0.left - 20) {
        // ignore: avoid_print
        print(
          '  RESPAWN t=${(i / 120).toStringAsFixed(3)} '
          'from=(${p0.left.toStringAsFixed(1)},${p0.top.toStringAsFixed(1)}) '
          'to=(${p1.left.toStringAsFixed(1)},${p1.top.toStringAsFixed(1)})',
        );
      }
    }
  });
}
