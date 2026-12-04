import 'dart:ui';

import 'package:crav_chicken_mobile/game/adventure.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';

/// Drives the public movement/jump controls through mandatory obstacles.
class AdventureControls {
  double _lastX = -1;
  double _stuck = 0;
  ArenaBoss? _lastBoss;
  bool _jumpingAtBoss = false;
  double? _kingLanding;

  void step(CravGame game, {bool avoidPits = true, bool avoidAttacks = true}) {
    final player = game.debugPlayer;
    final blocked = (player.left - _lastX).abs() < .01;
    _lastX = player.left;
    _stuck = blocked ? _stuck + 1 / 120 : 0;
    game.left = false;
    game.right = true;
    final incomingCannon = game.debugProjectiles.any(
      (shot) =>
          shot.center.dy >= 145 &&
          shot.center.dy <= 160 &&
          shot.center.dx >= player.left - 6 &&
          shot.center.dx <= player.right + 30,
    );
    game.setCrouch(
      incomingCannon ||
          game.debugTunnelRoofs.any(
            (roof) =>
                roof.right > player.left &&
                roof.left <= player.right + 12 &&
                player.bottom > roof.bottom &&
                player.bottom - 42 < roof.bottom,
          ),
    );

    final boss = game.debugArena;
    if (boss != null && boss.active) {
      _fight(game, boss, player, avoidAttacks);
    } else {
      final puzzle = game.debugPuzzles
          .where(
            (p) =>
                p.required &&
                !p.opened &&
                player.center.dx >= p.start + 20 &&
                player.center.dx <= p.door.left,
          )
          .firstOrNull;
      if (puzzle != null && puzzle.kind != PuzzleKind.pressure) {
        _solve(game, puzzle, player);
      } else {
        final enemy = game.debugPeppers
            .where(
              (rect) =>
                  rect.right > player.left &&
                  rect.left < player.right + (player.left < 512 ? 36 : 57) &&
                  rect.top < player.bottom + 10 &&
                  rect.bottom > player.top,
            )
            .firstOrNull;
        final nearEnemy = enemy != null;
        if (enemy != null &&
            player.left >= 512 &&
            !game.debugCrouched &&
            !game.debugGrounded &&
            game.debugVelocity.dy > 0 &&
            player.bottom >= enemy.top - 13 &&
            enemy.left - player.right < 29 &&
            enemy.left >= player.center.dx) {
          game.right = false;
          game.left = game.debugVelocity.dx > 7;
        }
        if (!game.debugGrounded &&
            (game.chapter.isForest
                ? player.left >= 1540 && player.left < 2780
                : player.left >= 1664 && player.left < 2048)) {
          _routeBetweenRafts(game, player);
        }
        final nearPit =
            avoidPits &&
            game.debugPitEdges().any(
              (edge) => edge > player.left && edge <= player.right + 20,
            );
        final ceilingAbove = game.debugSolids.any(
          (solid) =>
              solid.bottom <= player.top + 1 &&
              solid.bottom > player.top - 80 &&
              solid.right > player.left + 2 &&
              solid.left < player.right - 2,
        );
        final ledgeEnds =
            game.debugGrounded &&
            !game.debugCrouched &&
            player.left >= 512 &&
            player.bottom < 182 &&
            _needsLedgeJump(game, player);
        final activeTraps = game.debugRisingTrapHazards.toList();
        final pendingTraps = [...game.debugRisingTrapWarnings, ...activeTraps];
        final overTrap = activeTraps.any((trap) => trap.overlaps(player));
        final trapAhead = pendingTraps
            .where(
              (trap) =>
                  trap.right > player.left &&
                  trap.left < player.right + 40 &&
                  trap.left > player.right - 8,
            )
            .firstOrNull;
        final waitForTrap =
            avoidAttacks &&
            trapAhead != null &&
            !overTrap &&
            game.debugGrounded;
        if (waitForTrap) {
          game.right = false;
          game.left = false;
        }
        final incomingShot = game.debugProjectiles.any(
          (shot) =>
              shot.right > player.left - 8 &&
              shot.left < player.right + 38 &&
              shot.top < player.bottom &&
              shot.bottom > player.top - 22,
        );
        if (!waitForTrap &&
            game.debugGrounded &&
            !game.crouch &&
            !game.debugCrouched &&
            (nearEnemy ||
                (nearPit && !ceilingAbove) ||
                ledgeEnds ||
                incomingShot ||
                _stuck > .08)) {
          game.jump();
          _stuck = 0;
        }
      }
    }
    game.update(1 / 120);
  }

  void _routeBetweenRafts(CravGame game, Rect player) {
    final velocity = game.debugVelocity;
    final supports = game.debugSolids.where(
      (rect) =>
          rect.width >= 25 &&
          rect.right > player.left &&
          rect.left < player.right + 100 &&
          rect.top >= 110 &&
          rect.top <= 183,
    );
    Rect? target;
    for (final rect in supports) {
      var bottom = player.bottom;
      var fallSpeed = velocity.dy;
      var horizontal = velocity.dx;
      var x = player.center.dx;
      for (var i = 0; i < 120; i++) {
        final previous = bottom;
        fallSpeed += (fallSpeed < 0 ? 850 : 1120) / 120;
        horizontal = (horizontal + 660 / 120).clamp(-123, 123);
        x += horizontal / 120;
        bottom += fallSpeed / 120;
        if (fallSpeed <= 0 || previous > rect.top || bottom < rect.top) {
          continue;
        }
        if (x > rect.left - 5 &&
            player.center.dx < rect.right &&
            (target == null || rect.right > target.right)) {
          target = rect;
        }
        break;
      }
    }
    if (target == null) return;
    final coast = velocity.dx * velocity.dx.abs() / 1320;
    if (player.center.dx + coast > target.right - 4) {
      game.right = false;
      game.left = velocity.dx > 12;
    }
  }

  bool _needsLedgeJump(CravGame game, Rect player) {
    final local = game.debugSolids
        .where(
          (rect) => rect.right > player.left && rect.left < player.right + 65,
        )
        .toList();
    final supporting = local.where(
      (rect) =>
          (rect.top - player.bottom).abs() < .01 && rect.left < player.right,
    );
    if (supporting.isEmpty) return false;
    final end = supporting.reduce((a, b) => a.right > b.right ? a : b).right;
    if (player.right < end - 12) return false;
    final next = local.where(
      (rect) =>
          rect.right > end + 5 &&
          rect.left >= end - 4 &&
          (rect.top - player.bottom).abs() <= 36,
    );
    return next.any(
      (rect) => rect.top < player.bottom + 5 || rect.left > end + 7,
    );
  }

  void _solve(CravGame game, SegmentPuzzle puzzle, Rect player) {
    final target = puzzle.kind == PuzzleKind.keyDoor
        ? puzzle.key.center.dx
        : puzzle
              .pads[puzzle.kind == PuzzleKind.sequence
                  ? SegmentPuzzle.order.indexOf(puzzle.sequenceStep + 1)
                  : 0]
              .center
              .dx;
    final speed = game.debugVelocity.dx;
    final stop =
        player.center.dx +
        speed * speed.abs() / (game.debugGrounded ? 2200 : 1320);
    game.left = stop > target + 2;
    game.right = stop < target - 2;
    if (game.debugGrounded &&
        ((target - player.center.dx).abs() < 7 && speed.abs() < 50 ||
            puzzle.kind == PuzzleKind.keyDoor && _stuck > .07)) {
      game.jump();
      _stuck = 0;
    }
  }

  void _fight(CravGame game, ArenaBoss boss, Rect player, bool dodge) {
    if (_lastBoss != boss || boss.phase != BossPhase.exposed) {
      _jumpingAtBoss = false;
    }
    _lastBoss = boss;
    if (boss.isForest) {
      _fightForest(game, boss, player, dodge);
      return;
    }
    if (boss.isValleyLevelOne) {
      _fightKing(game, boss, player);
      return;
    }
    if (boss.phase == BossPhase.exposed) {
      _aim(game, player, boss.center, tolerance: 8);
      if (game.debugGrounded &&
          (!_jumpingAtBoss || _stuck > .1) &&
          ((player.center.dx - boss.center).abs() < 51 || _stuck > .1)) {
        game.jump();
        _jumpingAtBoss = true;
      }
      return;
    }
    if (!dodge) return;
    var standby = boss.center + 48;
    if (boss.phase == BossPhase.warning || boss.phase == BossPhase.attack) {
      if (boss.pattern == BossAttack.roots ||
          boss.pattern == BossAttack.icicles) {
        standby = boss.targetX >= boss.center + 12
            ? boss.center - 42
            : boss.center + 65;
      }
      if (boss.pattern == BossAttack.embers ||
          boss.pattern == BossAttack.sweep) {
        standby = boss.center + 81;
      }
      final ins = boss.warningTime - boss.elapsed;
      if (game.debugGrounded &&
          ((boss.pattern != BossAttack.wave &&
                  boss.phase == BossPhase.warning &&
                  ins < .25 &&
                  ins > .08) ||
              boss.hazards.any((rect) => rect.inflate(18).overlaps(player)))) {
        game.jump();
      }
    }
    if (player.center.dx < boss.center - 34 &&
        game.debugGrounded &&
        player.center.dx > boss.center - 55) {
      game.jump();
    }
    if (game.debugGrounded && _stuck > .12) game.jump();
    _aim(game, player, standby, tolerance: 5);
  }

  void _fightKing(CravGame game, ArenaBoss boss, Rect player) {
    final x = player.center.dx - boss.start;
    final exposed = boss.phase == BossPhase.exposed;
    void aim(double target) {
      final speed = game.debugVelocity.dx;
      final stoppingX =
          x + speed * speed.abs() / (game.debugGrounded ? 2200 : 1320);
      game.left = stoppingX > target + 2;
      game.right = stoppingX < target - 2;
    }

    if (!game.debugGrounded) {
      if (boss.phase == BossPhase.hurt) _kingLanding = 289;
      aim(_kingLanding ?? x);
      return;
    }

    _kingLanding = null;
    if (player.bottom <= 112 || (x > 260 && player.bottom <= 133)) {
      final onRight = x > 260;
      final collapsing = game.debugSolids.any(
        (solid) =>
            solid.top == player.bottom &&
            solid.overlaps(player.translate(0, 1)) &&
            boss.willCollapse(solid),
      );
      if (collapsing) {
        _kingLanding = onRight ? 218 : 289;
        aim(_kingLanding!);
        game.jump();
        return;
      }
      final standby = onRight ? 289.0 : 213.0;
      _kingLanding = exposed ? 248 : standby;
      aim(_kingLanding!);
      return;
    }

    final (approach, landing) = switch (player.bottom) {
      <= 133 => (160.0, 211.0),
      <= 155 => (101.0, 160.0),
      _ when x > 260 => (290.0, 289.0),
      _ => (53.0, 101.0),
    };
    aim(approach);
    if ((x - approach).abs() < 5 ||
        boss.hazards.any((hazard) => hazard.inflate(11).overlaps(player))) {
      _kingLanding = (x - approach).abs() < 12 ? landing : x;
      aim(_kingLanding!);
      game.jump();
    }
  }

  void _fightForest(CravGame game, ArenaBoss boss, Rect player, bool dodge) {
    final side = player.center.dx < boss.center ? -1 : 1;
    final distance = (player.center.dx - boss.center).abs();
    if (boss.phase == BossPhase.exposed) {
      _aim(game, player, boss.center, tolerance: 4);
      if (game.debugGrounded && distance < 40) game.jump();
      return;
    }

    final rootX = boss.targetX;
    final nearRoot = (rootX - player.center.dx).abs() < 54;
    final onSameSide = (rootX - boss.center) * side > 0;
    final moveOut = !onSameSide || (rootX - boss.center).abs() < 78;
    final standby = boss.center + side * (nearRoot && moveOut ? 120 : 55);
    if (!dodge ||
        boss.phase == BossPhase.intro ||
        boss.phase == BossPhase.hurt) {
      _aim(game, player, boss.center + side * 58, tolerance: 6);
      return;
    }
    if (boss.forestSeedAttack) {
      game.setCrouch(true);
      _aim(game, player, boss.center + side * 58, tolerance: 7);
      return;
    }

    _aim(game, player, standby.toDouble(), tolerance: 5);
    if (boss.phase == BossPhase.attack &&
        boss.health == 1 &&
        boss.attackProgress >= .64) {
      game.setCrouch(true);
    }
    if (game.debugGrounded &&
        boss.phase == BossPhase.warning &&
        boss.warningTime - boss.elapsed < .28 &&
        boss.warnings.any((root) => root.inflate(22).overlaps(player))) {
      game.jump();
    }
  }

  void _aim(
    CravGame game,
    Rect player,
    double target, {
    required double tolerance,
  }) {
    game.left = player.center.dx > target + tolerance;
    game.right = player.center.dx < target - tolerance;
  }
}
