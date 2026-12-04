import 'package:crav_chicken_mobile/game/adventure.dart';
import 'package:crav_chicken_mobile/game/campaign_progress.dart';
import 'package:crav_chicken_mobile/game/campaign_screen.dart';
import 'package:crav_chicken_mobile/game/campaign_ui.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:crav_chicken_mobile/game/endless_course.dart';
import 'package:crav_chicken_mobile/game/game_chapter.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'adventure_controls.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'la Cocina se completa desde el inicio con los controles reales',
    () async {
      const channel = MethodChannel('crav_chicken/endless_record');
      final messenger = binding.defaultBinaryMessenger;
      final records = <int, String>{};
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'readChapterStats') return records[call.arguments];
        if (call.method == 'saveChapterStats') {
          final args = call.arguments as Map;
          records[args['chapter'] as int] = args['stats'] as String;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final game = CravGame(chapter: GameChapter.kitchen);
      await game.onLoad();

      final phases = <int>{};
      for (
        var frame = 0;
        frame < 120 * 155 && !game.chapterComplete && game.hud.value.lives > 0;
        frame++
      ) {
        final boss = game.debugArena;
        final switchPuzzle = game.debugPuzzles
            .where(
              (puzzle) =>
                  !puzzle.opened &&
                  game.debugPlayer.left >= puzzle.start + 47 &&
                  game.debugPlayer.left < puzzle.door.left,
            )
            .firstOrNull;
        if (boss != null && boss.active) {
          if (boss.phase == BossPhase.attack) phases.add(boss.health);
          _fight(game, boss);
        } else if (switchPuzzle != null) {
          _climbToSwitch(game, switchPuzzle);
        } else {
          _cross(game);
        }
      }

      expect(
        game.chapterComplete,
        isTrue,
        reason:
            '${game.elapsedSeconds}s at ${game.debugPlayer}; ${game.hud.value}',
      );
      expect(game.elapsedSeconds, inInclusiveRange(90, 120));
      debugPrint(
        'Cocina prohibida: ${game.elapsedSeconds} s hasta la bandera.',
      );
      expect(phases, {3, 2, 1});
      expect(game.debugArena?.cleared, isTrue);
      expect(game.debugArena?.hazards, isEmpty);
      expect(game.debugArena?.solids, isEmpty);
      expect(game.progress.value, 100);
      game.update(.65);
      expect(game.showResult.value, isTrue);
      await game.progressSave;
      const progress = CampaignProgress();
      final stats = (score: game.hud.value.score, seconds: game.elapsedSeconds);
      expect(await progress.chapterStats(3), stats);
      await progress.completeChapter(3, (score: 0, seconds: 0));
      expect(await progress.chapterStats(3), stats);
    },
  );

  test('los conductos, bloques y plataformas respetan la hitbox del pollo', () {
    for (final plan in GameChapter.kitchen.segments) {
      final fixed = [...plan.ground, ...plan.ledges, ...plan.tunnelRoofs];
      for (final roof in plan.tunnelRoofs) {
        final clearance = SegmentPlan.floor - roof.bottom;
        expect(clearance, greaterThan(PlayerKinematics.crouchedHeight));
        expect(clearance, lessThan(PlayerKinematics.height));
      }
      for (final platform in plan.movingPlatforms) {
        for (var step = 0; step <= 32; step++) {
          final sample = platform.positionAt(platform.period * step / 32);
          expect(sample.left, greaterThanOrEqualTo(0));
          expect(sample.right, lessThanOrEqualTo(SegmentPlan.width));
          expect(fixed.any(sample.overlaps), isFalse);
          expect(plan.loose?.overlaps(sample) ?? false, isFalse);
        }
      }
      for (final box in plan.boxes) {
        final rest = Offset(box.x, box.floor - PlayerKinematics.height);
        final path = PlayerKinematics.jumpTrajectory(rest, horizontalSpeed: 0);
        final brick = Rect.fromLTWH(box.x, box.y, 18, 18);
        expect(brick.bottom, lessThan(rest.dy));
        expect(path.any(brick.overlaps), isTrue);
      }
      if (plan.switchPad case final pad?) {
        final padBottom = pad.bottom;
        final fromGround = PlayerKinematics.jumpTrajectory(
          Offset(pad.left, SegmentPlan.floor - PlayerKinematics.height),
          horizontalSpeed: 0,
        );
        final step = plan.ledges.first;
        final fromStep = PlayerKinematics.jumpTrajectory(
          Offset(
            step.right - PlayerKinematics.width,
            step.top - PlayerKinematics.height,
          ),
        );
        expect(fromGround.every((player) => player.top > padBottom), isTrue);
        expect(fromStep.any(pad.overlaps), isTrue);
      }
    }
  });

  test(
    'el Chef avisa cada fase, se puede agachar y las plataformas regresan',
    () {
      final boss = ArenaBoss(AdventureWorld.factory, 0, 3, isChef: true);
      const standing = Rect.fromLTWH(234, 141, 16, PlayerKinematics.height);
      const crouching = Rect.fromLTWH(
        240,
        159,
        16,
        PlayerKinematics.crouchedHeight,
      );
      boss.update(
        .01,
        const Rect.fromLTWH(45, 141, 16, PlayerKinematics.height),
      );
      boss.update(1, standing);

      void attack() {
        expect(boss.phase, BossPhase.warning);
        expect(boss.warnings, isNotEmpty);
        expect(boss.hazards, isEmpty);
        boss.update(boss.warningTime, standing);
        expect(boss.phase, BossPhase.attack);
      }

      void stomp() {
        boss.update(boss.attackTime, standing);
        expect(boss.phase, BossPhase.exposed);
        final descending = boss.body.translate(0, -30);
        expect(boss.stomp(descending, boss.body.top - 1, true), isTrue);
      }

      attack();
      boss.update(.45, standing);
      expect(boss.bodyX, lessThan(boss.center));
      stomp();
      boss.update(.62, standing);
      attack();
      final projectile = boss.hazards.first;
      expect(
        standing
            .shift(Offset(projectile.left - standing.left, 0))
            .overlaps(projectile),
        isTrue,
      );
      expect(
        crouching
            .shift(Offset(projectile.left - crouching.left, 0))
            .overlaps(projectile),
        isFalse,
      );
      stomp();
      boss.update(.62, standing);
      expect(boss.willCollapse(ArenaBoss.chefLeftLedge), isTrue);
      attack();
      expect(boss.isCollapsing(ArenaBoss.chefLeftLedge), isTrue);
      expect(boss.isCollapsing(ArenaBoss.chefRightLedge), isFalse);
      expect(
        boss.hazards.every((flame) => flame.bottom == SegmentPlan.floor),
        isTrue,
      );
      stomp();
      expect(boss.isCollapsing(ArenaBoss.chefLeftLedge), isFalse);
      expect(boss.cleared, isTrue);
    },
  );

  testWidgets(
    'la bandera del Jardín abre la Cocina y su meta lleva al desenlace',
    (tester) async {
      const channel = MethodChannel('crav_chicken/endless_record');
      final messenger = tester.binding.defaultBinaryMessenger;
      final records = <int, String>{1: '100,65'};
      var forestComplete = false;
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'readValleyFragment':
            return true;
          case 'readForestFragment':
            return forestComplete;
          case 'saveForestFragment':
            forestComplete = true;
          case 'readChapterStats':
            return records[call.arguments];
          case 'saveChapterStats':
            final args = call.arguments as Map;
            records[args['chapter'] as int] = args['stats'] as String;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final semantics = tester.ensureSemantics();
      try {
        Future<void> press(String label) async {
          final button = find.bySemanticsLabel(label).last;
          await tester.ensureVisible(button);
          await tester.tap(button);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 420));
          await tester.pump();
        }

        Future<CravGame> enter(GameChapter chapter) async {
          final game = tester
              .widget<GameWidget<CravGame>>(find.byType(GameWidget<CravGame>))
              .game!;
          for (var i = 0; !game.isLoaded && i < 10; i++) {
            await tester.pump(const Duration(milliseconds: 30));
          }
          expect(game.isLoaded, isTrue);
          expect(game.chapter, chapter);
          game.debugStartAtSegment(chapter.bossIndex);
          return game;
        }

        Widget app(Key key) => MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: CampaignScreen(key: key),
          ),
        );
        await tester.pumpWidget(app(const ValueKey(1)));
        await tester.pump();
        await press('CONTINUAR');
        await press('CONTINUAR AVENTURA');
        final forest = await enter(GameChapter.forest);
        final pilot = AdventureControls();
        for (var i = 0; i < 120 * 80 && !forest.chapterComplete; i++) {
          pilot.step(forest);
        }
        expect(forest.chapterComplete, isTrue);
        forest.update(.65);
        await tester.pump();
        await press('SIGUIENTE NIVEL');
        await tester.pumpAndSettle();
        expect(forestComplete, isTrue);
        expect(
          find.bySemanticsLabel('CAPÍTULO III — EL ÚLTIMO INGREDIENTE'),
          findsOneWidget,
          reason:
              'Pantalla: ${tester.widgetList<CampaignHeading>(find.byType(CampaignHeading)).map((heading) => heading.text).toList()}',
        );

        await press('ÚLTIMA MISIÓN');
        final kitchen = await enter(GameChapter.kitchen);
        for (var i = 0; i < 120 * 80 && !kitchen.chapterComplete; i++) {
          final boss = kitchen.debugArena!;
          if (boss.active) {
            _fight(kitchen, boss);
          } else {
            _cross(kitchen);
          }
        }
        expect(kitchen.chapterComplete, isTrue);
        final points = forest.hud.value.score + kitchen.hud.value.score + 100;
        kitchen.update(.65);
        await tester.pump();
        await tester.pumpAndSettle();
        expect(find.bySemanticsLabel('LA LIBERTAD'), findsOneWidget);
        await press('CONTINUAR');
        expect(find.bySemanticsLabel('UN PEQUEÑO HÉROE'), findsOneWidget);
        await press('VER RESULTADOS');
        expect(find.bySemanticsLabel('¡AVENTURA COMPLETADA!'), findsOneWidget);
        expect(
          find.textContaining('PUNTUACIÓN TOTAL: $points'),
          findsOneWidget,
        );
        expect(find.textContaining('FRAGMENTOS: 3/3'), findsOneWidget);
        expect(find.bySemanticsLabel('SIGUIENTE NIVEL'), findsNothing);
        await press('REPETIR AVENTURA');
        expect(find.bySemanticsLabel('PRÓLOGO 01/03'), findsOneWidget);
        expect(records.keys, hasLength(3));

        await tester.pumpWidget(app(const ValueKey(2)));
        await tester.pump();
        await press('CONTINUAR');
        expect(find.bySemanticsLabel('¡AVENTURA COMPLETADA!'), findsOneWidget);
        await press('SELECCIONAR NIVEL');
        expect(find.text('COMPLETADO'), findsNWidgets(3));
      } finally {
        semantics.dispose();
      }
    },
  );
}

void _aim(CravGame game, double target) {
  final stop =
      game.debugPlayer.center.dx +
      game.debugVelocity.dx *
          game.debugVelocity.dx.abs() /
          (game.debugGrounded ? 2200 : 1320);
  game.left = stop > target + 2;
  game.right = stop < target - 2;
}

void _climbToSwitch(CravGame game, SegmentPuzzle puzzle) {
  game.setCrouch(false);
  final player = game.debugPlayer;
  final onStep = player.bottom <= 155;
  final next = puzzle.start + (onStep ? 153 : 125);
  _aim(game, next);
  if (game.debugGrounded) game.jump();
  game.update(PlayerKinematics.step);
}

void _fight(CravGame game, ArenaBoss boss) {
  final player = game.debugPlayer;
  final exposed = boss.phase == BossPhase.exposed;
  game.setCrouch(!exposed && boss.health < 3);
  if (exposed) {
    _aim(game, boss.center);
    if (game.debugGrounded && (player.center.dx - boss.center).abs() < 41) {
      game.jump();
    }
  } else {
    final avoidVent =
        boss.health == 1 &&
        (boss.targetX - player.center.dx).abs() < 42 &&
        boss.phase != BossPhase.intro;
    _aim(game, boss.center - (avoidVent ? 76 : 44));
    if (boss.health == 3 &&
        game.debugGrounded &&
        boss.phase == BossPhase.attack &&
        (boss.body.inflate(18).overlaps(player) ||
            boss.hazards.any(
              (hazard) => hazard.inflate(23).overlaps(player),
            ))) {
      game.jump();
    }
  }
  game.update(PlayerKinematics.step);
}

void _cross(CravGame game) {
  final player = game.debugPlayer;
  final crouch =
      game.debugTunnelRoofs.any(
        (roof) => roof.right > player.left && roof.left < player.right + 12,
      ) ||
      game.debugProjectiles.any(
        (shot) =>
            shot.top >= 145 &&
            shot.bottom <= 159 &&
            shot.right > player.left - 23 &&
            shot.left < player.right + 23,
      );
  game.setCrouch(crouch);
  game.left = false;
  game.right = true;
  if (game.debugGrounded) {
    final supports = game.debugSolids.where(
      (solid) =>
          (solid.top - player.bottom).abs() < .1 &&
          solid.left < player.right &&
          solid.right > player.left,
    );
    final edge = supports.fold<double>(
      player.right,
      (end, solid) => end > solid.right ? end : solid.right,
    );
    final gap =
        edge - player.right < 8 &&
        !game.debugSolids.any(
          (solid) =>
              (solid.top - player.bottom).abs() < .1 &&
              solid.left <= edge &&
              solid.right > edge + 10,
        );
    final ledge = game.debugSolids.any(
      (solid) =>
          solid.left >= player.right - 2 &&
          solid.left < player.right + 25 &&
          solid.top >= player.bottom - 62 &&
          solid.top < player.bottom - 3 &&
          solid.bottom > player.top,
    );
    final enemy = game.debugPeppers.any(
      (rect) =>
          rect.right > player.left &&
          rect.left < player.right + 31 &&
          rect.top < player.bottom &&
          rect.bottom > player.top,
    );
    final trap =
        [...game.debugRisingTrapWarnings, ...game.debugRisingTrapHazards].any(
          (rect) =>
              (rect.height > 100 || player.bottom >= 182) &&
              rect.left >= player.right - 2 &&
              rect.left < player.right + 31,
        );
    if (trap) game.right = false;
    if (!trap && !crouch && (gap || ledge || enemy)) game.jump();
  }
  game.update(PlayerKinematics.step);
}
