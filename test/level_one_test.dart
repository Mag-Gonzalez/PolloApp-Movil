import 'dart:ui';

import 'package:crav_chicken_mobile/game/adventure.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:crav_chicken_mobile/game/endless_course.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('los segmentos del Valle conectan y sus objetos tienen apoyo', () {
    final inaccessibleBoxes = <String>[];
    expect(SegmentPlan.levelOne, hasLength(SegmentPlan.levelOneBossIndex));
    expect(
      SegmentPlan.levelOne.map((plan) => plan.sectionTitle).whereType<String>(),
      hasLength(7),
    );

    for (final (index, plan) in SegmentPlan.levelOne.indexed) {
      expect(plan.ground, isNotEmpty, reason: 'segmento $index');
      expect(plan.ground.first.left, 0, reason: 'segmento $index');
      expect(
        plan.ground.last.right,
        SegmentPlan.width,
        reason: 'segmento $index',
      );
      expect(
        plan.ground.every((ground) => ground.top == SegmentPlan.floor),
        isTrue,
        reason: 'segmento $index',
      );
      final fixedSurfaces = [...plan.ground, ...plan.ledges];
      for (final enemy in plan.enemies) {
        expect(
          fixedSurfaces.any((surface) => surface.top == enemy.floor),
          isTrue,
          reason: 'enemigo sin apoyo en segmento $index',
        );
      }
      for (final box in plan.boxes) {
        expect(
          fixedSurfaces.any((surface) => surface.top == box.floor),
          isTrue,
          reason: 'bloque sin apoyo en segmento $index',
        );
        if (box.y + 18 > box.floor - PlayerKinematics.height) {
          inaccessibleBoxes.add('$index: y=${box.y}, apoyo=${box.floor}');
        }
      }
      for (final roof in plan.tunnelRoofs) {
        for (final ledge in plan.ledges) {
          final intersectsTunnel =
              ledge.right > roof.left &&
              ledge.left < roof.right &&
              ledge.bottom > roof.bottom;
          if (intersectsTunnel) {
            expect(
              SegmentPlan.floor - ledge.bottom,
              greaterThanOrEqualTo(PlayerKinematics.crouchedHeight),
              reason: 'obstáculo bloquea el túnel en segmento $index',
            );
          }
        }
        expect(roof.left, greaterThanOrEqualTo(0));
        expect(roof.right, lessThanOrEqualTo(SegmentPlan.width));
        expect(
          SegmentPlan.floor - roof.bottom,
          greaterThanOrEqualTo(PlayerKinematics.crouchedHeight + 8),
          reason: 'túnel demasiado bajo en segmento $index',
        );
      }
      for (final platform in plan.movingPlatforms) {
        for (var step = 0; step <= 32; step++) {
          final rect = platform.positionAt(platform.period * step / 32);
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(SegmentPlan.width));
          expect(rect.top, greaterThanOrEqualTo(65));
          expect(rect.bottom, lessThan(SegmentPlan.floor));
          for (final fixed in [
            ...plan.ground,
            ...plan.ledges,
            ...plan.tunnelRoofs,
          ]) {
            expect(
              rect.overlaps(fixed),
              isFalse,
              reason: 'plataforma móvil atraviesa terreno en segmento $index',
            );
          }
        }
      }
      for (final pickup in plan.pickups) {
        expect(pickup.rect.left, greaterThanOrEqualTo(0));
        expect(pickup.rect.right, lessThanOrEqualTo(SegmentPlan.width));
        expect(pickup.rect.bottom, lessThanOrEqualTo(SegmentPlan.floor));
        final movingPositions = [
          for (final platform in plan.movingPlatforms) platform.positionAt(0),
          for (final platform in plan.movingPlatforms)
            platform.positionAt(platform.period / 2),
        ];
        final supports = [...fixedSurfaces, ...movingPositions];
        final solids = [
          ...fixedSurfaces,
          ...plan.tunnelRoofs,
          for (final box in plan.boxes) Rect.fromLTWH(box.x, box.y, 18, 18),
          ...movingPositions,
        ];
        var reachable = false;
        for (final support in supports) {
          for (
            var x = support.left;
            x <= support.right - PlayerKinematics.width;
            x += 4
          ) {
            final path = PlayerKinematics.jumpTrajectory(
              Offset(x, support.top - PlayerKinematics.height),
            );
            for (final position in path) {
              if (position.overlaps(pickup.rect)) {
                reachable = true;
                break;
              }
              if (solids.any(
                (solid) => solid != support && position.overlaps(solid),
              )) {
                break;
              }
            }
            if (reachable) break;
          }
          if (reachable) break;
        }
        expect(
          reachable,
          isTrue,
          reason: 'recompensa inalcanzable en segmento $index: ${pickup.rect}',
        );
      }
      if (plan.movingPlatforms.isEmpty && plan.loose == null) {
        final surfaces = [...plan.ground, ...plan.ledges];
        final solids = [
          ...surfaces,
          for (final box in plan.boxes) Rect.fromLTWH(box.x, box.y, 18, 18),
        ];
        final reachable = [plan.ground.first];
        for (var pass = 0; pass < surfaces.length; pass++) {
          for (final source in reachable.toList()) {
            for (final target in surfaces) {
              if (!reachable.contains(target) &&
                  PlayerKinematics.canJumpBetween(source, target, solids)) {
                reachable.add(target);
              }
            }
          }
        }
        expect(
          reachable.contains(plan.ground.last),
          isTrue,
          reason:
              'salida inalcanzable en segmento $index: ${plan.routeLabel}; '
              'alcanzadas=$reachable; superficies=$surfaces',
        );
      }
    }
    expect(inaccessibleBoxes, isEmpty, reason: inaccessibleBoxes.join('; '));

    expect(
      SegmentPlan.levelOne.where((plan) => plan.tunnelRoofs.isNotEmpty),
      hasLength(4),
    );
    expect(
      SegmentPlan.levelOne.where((plan) => plan.movingPlatforms.isNotEmpty),
      isNotEmpty,
    );
    expect(
      SegmentPlan.levelOne.any(
        (plan) => plan.puzzleKind == PuzzleKind.switchDoor,
      ),
      isTrue,
    );
  });

  test(
    'los túneles obligan a agacharse y permiten levantarse al salir',
    () async {
      final game = CravGame(seed: 41);
      await game.onLoad();
      game.debugStartAtLevelOneSegment(14);

      final chunkStart = 1168 + 14 * SegmentPlan.width;
      game.right = true;
      for (var i = 0; i < 100; i++) {
        game.update(1 / 120);
      }
      expect(game.debugPlayer.left, closeTo(chunkStart + 69 - 16, .1));
      expect(game.debugCrouched, isFalse);

      game.setCrouch(true);
      for (var i = 0; i < 100; i++) {
        game.update(1 / 120);
      }
      game.setCrouch(false);
      game.update(1 / 120);
      expect(game.debugCrouched, isTrue);
      expect(game.debugPlayer.height, PlayerKinematics.crouchedHeight);

      game.setCrouch(true);
      for (var i = 0; i < 480; i++) {
        game.update(1 / 120);
      }
      game.right = false;
      game.setCrouch(false);
      for (var i = 0; i < 40; i++) {
        game.update(1 / 120);
      }
      expect(game.debugPlayer.left, greaterThan(chunkStart + 300));
      expect(game.debugCrouched, isFalse);
      expect(game.debugPlayer.height, PlayerKinematics.height);
      expect(game.hud.value.lives, CravGame.startingLives);
    },
  );

  test(
    'la puerta del Valle requiere activar el interruptor desde abajo',
    () async {
      final game = CravGame(seed: 42);
      await game.onLoad();
      game.debugStartAtLevelOneSegment(38);
      final puzzle = game.debugPuzzles.single;
      expect(puzzle.kind, PuzzleKind.switchDoor);
      expect(puzzle.required, isTrue);
      expect(puzzle.opened, isFalse);
      expect(puzzle.solids, contains(puzzle.door));

      final targetX = puzzle.pads.single.center.dx;
      game.right = true;
      for (
        var i = 0;
        i < 240 && game.debugPlayer.center.dx < targetX - 2;
        i++
      ) {
        game.update(1 / 120);
      }
      game.right = false;
      game.left = true;
      for (var i = 0; i < 20; i++) {
        game.update(1 / 120);
      }
      game.left = false;
      for (var i = 0; i < 20; i++) {
        game.update(1 / 120);
      }
      game.jump();
      for (var i = 0; i < 16; i++) {
        game.update(1 / 120);
      }
      game.releaseJump();

      expect(
        puzzle.opened,
        isTrue,
        reason: 'player=${game.debugPlayer}, pad=${puzzle.pads.single}',
      );
      expect(puzzle.solids, isNot(contains(puzzle.door)));
    },
  );

  test(
    'el Rey alterna ondas, plataformas vulnerables y ventanas de pisotón',
    () {
      final boss = ArenaBoss(AdventureWorld.valley, 1200, 1);
      final player = Rect.fromLTWH(1270, 141, 16, PlayerKinematics.height);
      final collapsing = const Rect.fromLTWH(1337, 132, 49, 9);

      boss.update(.01, player);
      boss.update(1, player);
      expect(boss.phase, BossPhase.warning);
      expect(boss.willCollapse(collapsing), isTrue);

      boss.update(boss.warningTime, player);
      expect(boss.phase, BossPhase.attack);
      expect(boss.isCollapsing(collapsing), isTrue);
      boss.update(boss.attackTime, player);
      expect(boss.phase, BossPhase.exposed);
      expect(boss.hazards, isEmpty);
      expect(boss.exposedTime, greaterThan(2.45));

      final chicken = Rect.fromLTWH(
        boss.center - 8,
        boss.body.top - 22,
        16,
        24,
      );
      expect(boss.stomp(chicken, boss.body.top - 1, true), isTrue);
      expect(boss.health, 2);
    },
  );
}
