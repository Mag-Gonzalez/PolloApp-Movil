import 'package:crav_chicken_mobile/game/adventure.dart';
import 'package:crav_chicken_mobile/game/character_animation.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:crav_chicken_mobile/game/endless_course.dart';
import 'package:flutter_test/flutter_test.dart';

import 'adventure_controls.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('el modo de desarrollo abre una fase y un jefe directamente', () async {
    final game = CravGame(seed: 42);
    await game.onLoad();

    game.debugStartAt(5, phase: 3);
    expect(game.debugAdventureLevel, 5);
    expect(game.debugPuzzles, isNotEmpty);

    game.debugStartAt(6, phase: 6);
    expect(game.debugArena?.world, AdventureWorld.night);
  });

  test(
    'el curso mezcla mecánicas tras completar la primera rotación',
    () async {
      final game = CravGame(seed: 42);
      await game.onLoad();

      game.debugStartAt(7, phase: 2);

      expect(game.debugRisingTrapCount, greaterThan(0));
      expect(game.debugShooterCount, greaterThan(0));
    },
  );

  test('el tirador del jardín dispara durante una partida', () async {
    final game = CravGame(seed: 42);
    await game.onLoad();
    game.debugStartAt(2);
    final controls = AdventureControls();

    for (var i = 0; i < 600 && game.debugProjectiles.isEmpty; i++) {
      controls.step(game);
    }

    expect(game.debugProjectiles, isNotEmpty);
  });

  test(
    'las balsas del océano transportan al pollo sin atravesar el terreno',
    () async {
      final game = CravGame(seed: 42);
      await game.onLoad();
      game.debugStartAt(3);
      final initialPlatform = game.debugMovingPlatforms.first;
      game.debugPlaceOnMovingPlatform(0);
      final initialOffset = game.debugPlayer.left - initialPlatform.left;

      for (var i = 0; i < 90; i++) {
        game.update(1 / 120);
      }

      final currentPlatform = game.debugMovingPlatforms.first;
      expect(currentPlatform.left, greaterThan(initialPlatform.left));
      expect(
        game.debugPlayer.left - currentPlatform.left,
        closeTo(initialOffset, .1),
      );
      expect(game.debugPlayer.bottom, closeTo(currentPlatform.top, .1));
    },
  );

  test(
    'el prólogo conserva el secreto y continúa después de la antigua meta',
    () async {
      final game = CravGame(seed: 42);
      await game.onLoad();
      var foundSecret = false;
      _runRight(
        game,
        until: () {
          foundSecret |= game.activePower.value?.power == PowerUp.legendary;
          return game.debugPlayer.left >= 1320;
        },
      );
      expect(game.debugPlayer.left, greaterThanOrEqualTo(1320));
      expect(game.debugRespawnX, greaterThan(1151));
      expect(foundSecret, isTrue);
      expect(game.hud.value.score, greaterThanOrEqualTo(200));
      expect(game.showResult.value, isFalse);
    },
  );

  test(
    'el curso se mantiene acotado en una partida de larga distancia',
    () async {
      final game = CravGame(seed: 42);
      await game.onLoad();
      game.debugStartAt(2, phase: 0);
      game.update(1 / 120);
      final startingMeters = game.run.value.meters;
      final themes = <String>{};
      var maxChunks = 0;
      _runRight(
        game,
        until: () {
          themes.add(game.run.value.theme.name);
          if (game.debugChunkCount > maxChunks) {
            maxChunks = game.debugChunkCount;
          }
          return game.run.value.meters - startingMeters >= 600;
        },
      );
      expect(
        game.run.value.meters - startingMeters,
        greaterThanOrEqualTo(600),
        reason: '${game.hud.value} ${game.debugPlayer}',
      );
      expect(game.run.value.difficulty, 8);
      expect(themes.length, greaterThanOrEqualTo(2));
      expect(maxChunks, lessThanOrEqualTo(8));
      expect(game.debugRespawnX, greaterThan(5000));
      expect(game.showResult.value, isFalse);
    },
  );

  test('una caída en un segmento generado usa su checkpoint y el reinicio recupera el Valle', () async {
    final game = CravGame(seed: 42);
    await game.onLoad();
    game.debugStartAtTemplate(4);
    final first = game.debugChunkKinds.first;
    _runRight(
      game,
      until: () {
        final player = game.debugPlayer;
        return game.debugRespawnX > 1168 &&
            game.debugGrounded &&
            player.bottom == 183 &&
            game
                .debugPitEdges(openOnly: true)
                .any(
                  (edge) =>
                      edge - player.right > 13 && edge - player.right < 19,
                );
      },
    );
    expect(
      game.debugRespawnX,
      greaterThan(1168),
      reason: '${game.debugPlayer} lives=${game.hud.value.lives}',
    );
    final checkpoint = game.debugRespawnX;
    final meters = game.run.value.meters;
    final before = game.hud.value;
    expect(before.lives, greaterThan(1));

    game.right = true;
    for (var i = 0; i < 250 && game.hud.value.lives == before.lives; i++) {
      game.update(1 / 120);
    }
    game.right = false;
    expect(
      game.hud.value.lives,
      before.lives - 1,
      reason: '${game.debugPlayer} ${game.debugPitEdges().toList()}',
    );
    for (var i = 0; i < 43; i++) {
      game.update(1 / 120);
    }
    expect(game.debugPlayer.center.dx, checkpoint);
    expect(game.run.value.meters, greaterThanOrEqualTo(meters));
    expect(game.hud.value.score, before.score);
    expect(game.hud.value.sauces, before.sauces);

    game.restart();
    expect(game.hud.value.lives, CravGame.startingLives);
    expect(game.debugChunkCount, 0);
    _runRight(game, until: () => game.debugChunkKinds.isNotEmpty);
    expect(game.debugChunkKinds.first, SegmentKind.gap);
    expect(first, SegmentKind.gap);
  });

  test(
    'acepta saltos cerca del aterrizaje y después de salir de un borde',
    () async {
      final game = CravGame();
      await game.onLoad();
      game.jump();
      var descendingNearFloor = false;
      for (var i = 0; i < 120; i++) {
        final previous = game.debugPlayer.bottom;
        game.update(1 / 120);
        final bottom = game.debugPlayer.bottom;
        if (bottom > previous && bottom >= 168 && !game.debugGrounded) {
          descendingNearFloor = true;
          break;
        }
      }
      expect(descendingNearFloor, isTrue);
      game.jump();
      for (var i = 0; i < 18; i++) {
        game.update(1 / 120);
      }
      expect(game.debugPlayerClip, CharacterClip.jump);
      expect(game.debugPlayer.bottom, lessThan(160));

      game.restart();
      _runRight(
        game,
        until: () => game.debugGrounded && game.debugPlayer.bottom == 130,
      );
      expect(game.debugPlayer.bottom, 130);
      game.right = true;
      for (var i = 0; i < 120 && game.debugGrounded; i++) {
        game.update(1 / 120);
      }
      expect(game.debugGrounded, isFalse);
      final edge = game.debugPlayer.bottom;
      game.jump();
      game.update(1 / 120);
      expect(game.debugPlayer.bottom, lessThan(edge));
    },
  );

  test('el daño después del checkpoint reaparece junto a la señal', () async {
    final game = CravGame();
    await game.onLoad();
    _runRight(game, until: () => game.debugCheckpoint);
    expect(game.debugCheckpoint, isTrue);
    final before = game.hud.value;
    // If the approach earned a shield, let it expire before meeting the pickle.
    game.right = false;
    for (var i = 0; i < 1250; i++) {
      game.update(1 / 120);
    }

    game.right = true;
    for (var i = 0; i < 360 && game.hud.value.lives == before.lives; i++) {
      game.update(1 / 120);
    }
    game.right = false;
    expect(game.hud.value.lives, before.lives - 1);
    for (var i = 0; i < 42; i++) {
      game.update(1 / 120);
    }
    expect(game.debugPlayer.center.dx, 805);
    expect(game.debugCheckpoint, isTrue);
    expect(game.hud.value.score, before.score);
    expect(game.hud.value.sauces, before.sauces);
  });

  test(
    'la plataforma de impulso lanza por encima de un salto normal',
    () async {
      final game = CravGame();
      await game.onLoad();
      _runRight(game, until: () => game.debugPlayer.center.dx >= 950);
      expect(game.debugPlayer.center.dx, greaterThanOrEqualTo(950));
      var highest = game.debugPlayer.bottom;
      for (var i = 0; i < 150; i++) {
        game.update(1 / 120);
        final bottom = game.debugPlayer.bottom;
        if (bottom < highest) highest = bottom;
      }
      expect(highest, lessThan(65));
    },
  );

  test('las cajas especiales activan el turbo y el salto mejorado', () async {
    for (final (target, power) in [
      (420.0, PowerUp.hot),
      (580.0, PowerUp.mustard),
    ]) {
      final game = CravGame();
      await game.onLoad();
      if (power == PowerUp.mustard) {
        _runRight(game, until: () => game.debugPlayer.left >= 728);
        for (var i = 0; i < 140; i++) {
          game.update(1 / 120);
        }
        game.left = true;
        for (var i = 0; i < 400 && game.debugPlayer.left > 600; i++) {
          game.update(1 / 120);
        }
        game.left = false;
      } else {
        _runRight(game, until: () => game.debugPlayer.left >= target);
      }
      for (var i = 0; i < 90; i++) {
        game.update(1 / 120);
      }
      for (var i = 0; i < 140; i++) {
        final x = game.debugPlayer.left;
        game.right = x < target + 12;
        game.left = x > target + 15;
        game.update(1 / 120);
      }
      game.right = game.left = false;
      game.jump();
      for (var i = 0; i < 70; i++) {
        game.update(1 / 120);
      }
      game.left = true;
      for (var i = 0; i < 45 && game.activePower.value?.power != power; i++) {
        game.update(1 / 120);
      }
      expect(game.activePower.value?.power, power);
      expect(game.activePower.value?.seconds, 8);
    }
  });
}

void _runRight(CravGame game, {required bool Function() until}) {
  final controls = AdventureControls();
  for (var i = 0; i < 120 * 300 && !until() && game.hud.value.lives > 0; i++) {
    controls.step(game);
  }
  game.left = false;
  game.right = false;
}
