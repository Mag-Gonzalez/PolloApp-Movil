import 'package:crav_chicken_mobile/game/adventure.dart';
import 'package:crav_chicken_mobile/game/character_animation.dart';
import 'package:crav_chicken_mobile/game/campaign_progress.dart';
import 'package:flutter/services.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:crav_chicken_mobile/game/endless_course.dart';
import 'package:flutter_test/flutter_test.dart';

import 'adventure_controls.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test('los cañones del túnel disparan durante el capítulo', () async {
    final game = CravGame();
    await game.onLoad();
    game.debugStartAtLevelOneSegment(14);
    for (var i = 0; i < 200 && game.debugProjectiles.isEmpty; i++) {
      game.update(1 / 120);
    }
    expect(game.debugCannonCount, greaterThan(0));
    expect(game.debugProjectiles, isNotEmpty);
  });

  test('las plataformas del Valle transportan al pollo', () async {
    final game = CravGame();
    await game.onLoad();
    game.debugStartAtLevelOneSegment(3);
    final before = game.debugMovingPlatforms.first;
    game.debugPlaceOnMovingPlatform(0);
    final offset = game.debugPlayer.left - before.left;
    for (var i = 0; i < 40; i++) {
      game.update(1 / 120);
    }
    final after = game.debugMovingPlatforms.first;
    expect(after.top, isNot(before.top));
    expect(game.debugPlayer.left - after.left, closeTo(offset, .1));
    expect(game.debugPlayer.bottom, closeTo(after.top, .1));
  });

  test(
    'el inicio conserva el secreto y enlaza con la entrada del Valle',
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
    'el jefe entrega un fragmento y solo la bandera completa el capítulo',
    () async {
      const channel = MethodChannel('crav_chicken/endless_record');
      final messenger = binding.defaultBinaryMessenger;
      var stored = false;
      var saves = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'readValleyFragment') return stored;
        if (call.method == 'saveValleyFragment') {
          stored = true;
          saves++;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final game = CravGame();
      await game.onLoad();
      game.debugStartAtLevelOneSegment(SegmentPlan.levelOneBossIndex);
      _runRight(game, until: () => game.fragmentRecovered);
      expect(
        game.fragmentRecovered,
        isTrue,
        reason:
            '${game.hud.value} ${game.debugPlayer} ${game.debugArena?.phase}',
      );
      expect(game.chapterComplete, isFalse);
      expect(game.debugArena?.phase, BossPhase.defeated);
      final score = game.hud.value.score;
      _runRight(game, until: () => game.chapterComplete);
      expect(game.chapterComplete, isTrue);
      final lastPosition = game.debugPlayer;
      final elapsed = game.elapsedSeconds;
      game.update(1);
      expect(await const CampaignProgress().hasValleyFragment(), isTrue);
      expect(saves, 1);
      expect(game.progress.value, 100);
      expect(game.showResult.value, isTrue);
      expect(game.debugPlayerClip, CharacterClip.celebrate);
      expect(game.debugPlayer, lastPosition);
      expect(game.elapsedSeconds, elapsed);
      expect(game.hud.value.score, score);
      game.restart();
      expect(game.chapterComplete, isFalse);
      expect(game.fragmentRecovered, isFalse);
      expect(game.progress.value, 0);
    },
  );

  test('el Valle se puede recorrer desde la entrada hasta la bandera', () async {
    final game = CravGame();
    await game.onLoad();
    final pilot = AdventureControls();
    for (
      var i = 0;
      i < 120 * 290 && !game.chapterComplete && game.hud.value.lives > 0;
      i++
    ) {
      final old = game.debugPlayer;
      final lives = game.hud.value.lives;
      pilot.step(game);
      if (lives != game.hud.value.lives) {
        // ignore: avoid_print
        print(
          't=${game.elapsedSeconds} lives=$lives -> ${game.hud.value.lives}, pre=$old actual=${game.debugPlayer} checkpoint=${game.debugRespawnX}',
        );
      }
    }

    expect(
      game.chapterComplete,
      isTrue,
      reason:
          '${game.hud.value} ${game.debugPlayer} ${game.debugSectionTitles} tiempo ${game.elapsedSeconds}',
    );
    expect(game.elapsedSeconds, lessThan(240));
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
