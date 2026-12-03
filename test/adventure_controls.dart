import 'dart:ui';

import 'package:crav_chicken_mobile/game/adventure.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';

/// Drives the public movement/jump controls through mandatory obstacles.
class AdventureControls {
  double _lastX = -1;
  double _stuck = 0;
  ArenaBoss? _lastBoss;
  bool _jumpingAtBoss = false;

  void step(CravGame game, {bool avoidPits = true, bool avoidAttacks = true}) {
    final player = game.debugPlayer;
    final blocked = (player.left - _lastX).abs() < .01;
    _lastX = player.left;
    _stuck = blocked ? _stuck + 1 / 120 : 0;
    game.left = false;
    game.right = true;

    final boss = game.debugArena;
    if (boss != null && !boss.cleared && player.center.dx >= boss.start + 60) {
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
        final nearEnemy = game.debugPeppers.any(
          (rect) =>
              rect.right > player.left &&
              rect.left < player.right + 36 &&
              rect.top < player.bottom &&
              rect.bottom > player.top,
        );
        final nearPit =
            avoidPits &&
            game.debugPitEdges().any(
              (edge) => edge > player.right && edge - player.right <= 17,
            );
        if (game.debugGrounded && (nearEnemy || nearPit || _stuck > .08)) {
          game.jump();
          _stuck = 0;
        }
      }
    }
    game.update(1 / 120);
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
    _aim(game, player, target, tolerance: 5);
    if (game.debugGrounded &&
        ((target - player.center.dx).abs() < 6 ||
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
    if (boss.phase == BossPhase.exposed) {
      _aim(game, player, boss.center, tolerance: 8);
      if (game.debugGrounded &&
          !_jumpingAtBoss &&
          (player.center.dx - boss.center).abs() < 51) {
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
          ((boss.phase == BossPhase.warning && ins < .25 && ins > .08) ||
              boss.hazards.any((rect) => rect.inflate(18).overlaps(player)))) {
        game.jump();
      }
    }
    if (player.center.dx < boss.center - 34 &&
        game.debugGrounded &&
        player.center.dx > boss.center - 55) {
      game.jump();
    }
    _aim(game, player, standby, tolerance: 5);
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
