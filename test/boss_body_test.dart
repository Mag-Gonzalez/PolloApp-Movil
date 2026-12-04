import 'package:crav_chicken_mobile/game/adventure.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:crav_chicken_mobile/game/game_chapter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final chapter in [
    GameChapter.valley,
    GameChapter.forest,
    GameChapter.kitchen,
  ]) {
    test(
      '${chapter.hudLabel}: contacto, agachado, retroceso y pisotón',
      () async {
        final game = CravGame(chapter: chapter, saveProgress: false);
        await game.onLoad();
        game.debugStartAtSegment(chapter.bossIndex);
        final boss = game.debugArena!;
        boss.phase = BossPhase.exposed;
        final body = boss.body;
        game.debugPlacePlayer(Offset(body.right + 16, body.bottom));
        game.left = true;
        final lives = game.hud.value.lives;
        for (var i = 0; i < 60 && game.hud.value.lives == lives; i++) {
          game.update(1 / 120);
        }

        expect(game.hud.value.lives, lives - 1);
        expect(boss.health, boss.maxHealth);
        expect(game.debugPlayer.left, greaterThanOrEqualTo(body.right));
        expect(game.debugVelocity.dx, greaterThan(0));
        expect(game.debugVelocity.dy, lessThan(0));

        // Keep advancing through the recovery period, including low through a
        // ledge if the arena has one on this side.
        game.setCrouch(true);
        var crouchedBesideBoss = false;
        for (var i = 0; i < 145; i++) {
          game.update(1 / 120);
          expect(boss.body.overlaps(game.debugPlayer), isFalse);
          expect(game.debugSolids.any(game.debugPlayer.overlaps), isFalse);
          expect(game.hud.value.lives, lives - 1);
          if (game.debugCrouched &&
              game.debugPlayer.left <= boss.body.right + 1) {
            crouchedBesideBoss = true;
          }
        }
        expect(crouchedBesideBoss, isTrue);
        expect(boss.health, boss.maxHealth);
        game.left = false;
        game.right = true;
        game.setCrouch(false);
        for (var i = 0; i < 75; i++) {
          game.update(1 / 120);
        }
        game.right = false;

        // A guarded landing rebounds without dealing a hit to either character.
        boss.phase = BossPhase.intro;
        boss.elapsed = 0;
        game.debugPlacePlayer(
          Offset(boss.body.center.dx, boss.body.top - 5),
          grounded: false,
        );
        for (var i = 0; i < 30 && game.debugVelocity.dy >= 0; i++) {
          game.update(1 / 120);
        }
        expect(game.debugVelocity.dy, lessThan(0));
        expect(boss.health, boss.maxHealth);
        expect(game.hud.value.lives, lives - 1);

        // Descend directly from a jump over the boss during the open window.
        boss.phase = BossPhase.exposed;
        boss.elapsed = 0;
        game.debugPlacePlayer(
          Offset(boss.body.center.dx, boss.body.top - 5),
          grounded: false,
        );
        for (var i = 0; i < 30 && boss.health == boss.maxHealth; i++) {
          game.update(1 / 120);
        }
        expect(boss.health, boss.maxHealth - 1);
        expect(game.hud.value.lives, lives - 1);
        expect(game.debugVelocity.dy, lessThan(0));

        boss.phase = BossPhase.exposed;
        boss.elapsed = 0;
        boss.health = 1;
        game.debugPlacePlayer(
          Offset(boss.body.center.dx, boss.body.top - 5),
          grounded: false,
        );
        for (var i = 0; i < 30 && !boss.cleared; i++) {
          game.update(1 / 120);
        }
        expect(boss.cleared, isTrue);
        expect(game.fragmentRecovered, isTrue);

        final recoveredLives = game.hud.value.lives;
        game.debugPlacePlayer(Offset(body.right + 16, body.bottom));
        game.left = true;
        for (var i = 0; i < 65; i++) {
          game.update(1 / 120);
        }
        expect(game.debugPlayer.center.dx, lessThan(body.left));
        expect(game.hud.value.lives, recoveredLives);
      },
    );
  }

  test(
    'la embestida del Chef separa al pollo de la reja sin atravesarla',
    () async {
      final game = CravGame(chapter: GameChapter.kitchen, saveProgress: false);
      await game.onLoad();
      game.debugStartAtSegment(game.chapter.bossIndex);
      final boss = game.debugArena!;
      game.debugPlacePlayer(Offset(boss.entry.right + 8, boss.body.bottom));
      boss.phase = BossPhase.intro;
      boss.elapsed = 1;
      game.update(1 / 120);

      final restingBody = boss.body;
      boss.phase = BossPhase.attack;
      boss.elapsed = boss.attackTime * .36 - .06;
      final lives = game.hud.value.lives;
      for (var i = 0; i < 18; i++) {
        game.update(1 / 120);
        expect(boss.body.overlaps(game.debugPlayer), isFalse);
        expect(game.debugSolids.any(game.debugPlayer.overlaps), isFalse);
        expect(game.debugPlayer.left, greaterThanOrEqualTo(boss.entry.right));
      }
      expect(boss.body.center.dx, lessThan(restingBody.center.dx - 150));
      expect(game.debugPlayer.bottom, lessThanOrEqualTo(boss.body.top));
      expect(game.hud.value.lives, lives - 1);
      boss.health = 2;
      expect(boss.body.center.dx, restingBody.center.dx);
    },
  );
}
