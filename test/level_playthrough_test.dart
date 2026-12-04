import 'package:crav_chicken_mobile/game/adventure.dart';
import 'package:crav_chicken_mobile/game/campaign_progress.dart';
import 'package:crav_chicken_mobile/game/character_animation.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:crav_chicken_mobile/game/endless_course.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'adventure_controls.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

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
          return game.debugPlayer.left >= 436;
        },
      );
      expect(foundSecret, isTrue, reason: 'no se alcanzó el secreto');
      expect(game.debugRespawnX, closeTo(430, .001));
      expect(game.hud.value.score, greaterThanOrEqualTo(200));
      expect(game.showResult.value, isFalse);
      expect(game.hud.value.lives, CravGame.startingLives);

      _runRight(game, until: () => game.debugPlayer.left >= 560);
      expect(game.debugRespawnX, closeTo(542, .001));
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
      i < 120 * 240 && !game.chapterComplete && game.hud.value.lives > 0;
      i++
    ) {
      pilot.step(game);
    }

    expect(
      game.chapterComplete,
      isTrue,
      reason:
          '${game.hud.value} ${game.debugPlayer} ${game.debugSectionTitles} tiempo ${game.elapsedSeconds}',
    );
    expect(game.elapsedSeconds, lessThan(240));
  });

  test('acepta saltos cerca del aterrizaje y después del borde', () async {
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
  });

  test('el daño después del checkpoint reaparece junto a la señal', () async {
    final game = CravGame();
    await game.onLoad();
    game.debugStartAtLevelOneSegment(0);
    expect(game.debugCheckpoint, isTrue);
    final before = game.hud.value;
    game.right = true;
    for (var i = 0; i < 600 && game.hud.value.lives == before.lives; i++) {
      game.update(1 / 120);
    }
    game.right = false;
    expect(game.hud.value.lives, before.lives - 1);
    for (var i = 0; i < 42; i++) {
      game.update(1 / 120);
    }
    expect(game.debugPlayer.center.dx, closeTo(game.debugRespawnX, .001));
    expect(game.debugRespawnX, closeTo(542, .001));
    expect(game.debugCheckpoint, isTrue);
  });

  test(
    'la plataforma de impulso lanza por encima de un salto normal',
    () async {
      final game = CravGame();
      await game.onLoad();
      _runRight(game, until: () => game.debugPlayer.left >= 400);
      expect(game.debugPlayer.left, greaterThanOrEqualTo(400));
      var highest = game.debugPlayer.bottom;
      for (var i = 0; i < 150; i++) {
        game.update(1 / 120);
        final bottom = game.debugPlayer.bottom;
        if (bottom < highest) highest = bottom;
      }
      expect(highest, lessThan(50));
    },
  );

  test('la caja especial activa el turbo', () async {
    final game = CravGame();
    await game.onLoad();
    game.debugStartAtLevelOneSegment(0);
    game.right = true;
    for (var i = 0; i < 120 && game.debugPlayer.left < 582; i++) {
      game.update(1 / 120);
    }
    game.right = false;
    game.jump();
    for (var i = 0; i < 58; i++) {
      game.update(1 / 120);
    }
    game.left = true;
    for (var i = 0; i < 30; i++) {
      game.update(1 / 120);
    }
    game.left = false;
    for (var i = 0; i < 40; i++) {
      game.update(1 / 120);
    }
    expect(game.activePower.value?.power, PowerUp.hot);
    expect(game.activePower.value?.seconds, 8);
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
