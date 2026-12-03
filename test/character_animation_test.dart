import 'package:crav_chicken_mobile/game/character_animation.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'la animación sigue el desplazamiento, el vuelo y el aterrizaje',
    () async {
      final game = CravGame();
      await game.onLoad();

      expect(game.debugPlayerClip, CharacterClip.idle);
      game.right = true;
      game.update(1 / 60);
      expect(game.debugPlayerClip, CharacterClip.walk);
      for (var i = 0; i < 29; i++) {
        game.update(1 / 60);
      }
      expect(game.debugPlayerClip, CharacterClip.run);

      game.right = false;
      game.jump();
      final seen = <CharacterClip>{};
      for (var i = 0; i < 90; i++) {
        game.update(1 / 60);
        seen.add(game.debugPlayerClip);
      }
      expect(
        seen,
        containsAllInOrder([
          CharacterClip.jump,
          CharacterClip.fall,
          CharacterClip.land,
          CharacterClip.idle,
        ]),
      );
    },
  );

  test(
    'el daño y la muerte anteceden al aviso de fin y se reinician',
    () async {
      final game = CravGame();
      await game.onLoad();

      var tookDamage = false;
      for (var i = 0; i < 600 && game.hud.value.lives > 0; i++) {
        final target = game.debugPeppers.first.center.dx;
        final player = game.debugPlayer.center.dx;
        game.right = player < target - 2;
        game.left = player > target + 2;
        game.update(1 / 60);
        tookDamage |= game.debugPlayerClip == CharacterClip.hurt;
      }
      expect(tookDamage, isTrue);
      expect(game.hud.value.lives, 0);
      expect(game.debugPlayerClip, CharacterClip.death);
      expect(game.showResult.value, isFalse);
      final position = game.debugPlayer;
      game.update(CharacterClip.death.duration);
      expect(game.showResult.value, isTrue);
      expect(game.debugPlayer, position);

      game.restart();
      expect(game.debugPlayerClip, CharacterClip.idle);
      expect(game.showResult.value, isFalse);
      expect(game.hud.value.lives, 3);
    },
  );
}
