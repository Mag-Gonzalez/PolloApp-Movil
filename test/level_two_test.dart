import 'package:crav_chicken_mobile/game/adventure.dart';
import 'package:crav_chicken_mobile/game/campaign_progress.dart';
import 'package:crav_chicken_mobile/game/character_animation.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:crav_chicken_mobile/game/endless_course.dart';
import 'package:crav_chicken_mobile/game/game_chapter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'adventure_controls.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test('el Jardín conecta sus tramos y desemboca en la arena y la salida', () {
    const chapter = GameChapter.forest;
    final segments = chapter.segments;

    expect(segments, hasLength(SegmentPlan.forestBossIndex));
    expect(
      segments.map((plan) => plan.sectionTitle).whereType<String>(),
      hasLength(6),
    );
    expect(chapter.openingWidth, 448);
    expect(chapter.bossIndex, SegmentPlan.forestBossIndex);
    expect(chapter.chapterEnd, 448 + 10 * SegmentPlan.width);
    expect(chapter.finishX, chapter.chapterEnd - 78);

    final inaccessibleBoxes = <String>[];
    for (final (index, plan) in segments.indexed) {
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
        expect(roof.left, greaterThanOrEqualTo(0));
        expect(roof.right, lessThanOrEqualTo(SegmentPlan.width));
        expect(
          SegmentPlan.floor - roof.bottom,
          greaterThanOrEqualTo(PlayerKinematics.crouchedHeight + 8),
          reason: 'túnel demasiado bajo en segmento $index',
        );
        expect(
          SegmentPlan.floor - roof.bottom,
          lessThan(PlayerKinematics.height),
          reason: 'el túnel no obliga a agacharse en segmento $index',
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

    for (final ledge in chapter.arena.ledges) {
      expect(ledge.left, greaterThanOrEqualTo(0));
      expect(ledge.right, lessThanOrEqualTo(SegmentPlan.width));
      expect(ledge.top, lessThan(SegmentPlan.floor));
    }
  });

  test('el Guardián alterna raíces y semillas, con ventana de pisotón', () {
    final boss = ArenaBoss(AdventureWorld.forest, 3520, 2);
    final player = Rect.fromLTWH(3740, 141, 16, PlayerKinematics.height);

    expect(boss.maxHealth, 3);
    expect(boss.warningTime, closeTo(.92, .001));
    expect(boss.exposedTime, closeTo(2.7, .001));

    boss.update(.01, player);
    boss.update(1, player);
    expect(boss.phase, BossPhase.warning);
    expect(boss.instruction, 'Salta las raíces');
    expect(boss.warnings, isNotEmpty);

    boss.update(boss.warningTime, player);
    expect(boss.phase, BossPhase.attack);
    final roots = boss.hazards.toList();
    expect(roots, isNotEmpty);
    expect(roots.every((hazard) => hazard.bottom >= adventureFloor), isTrue);
    boss.update(boss.attackTime, player);
    expect(boss.phase, BossPhase.exposed);

    boss.update(boss.exposedTime, player);
    expect(boss.phase, BossPhase.warning);
    expect(boss.instruction, 'Agáchate ante las semillas');
    boss.update(boss.warningTime, player);
    expect(boss.phase, BossPhase.attack);
    final seeds = boss.hazards.toList();
    expect(seeds, isNotEmpty);
    final seed = seeds.first;
    expect(seed.top, 149);
    final crouched = Rect.fromLTWH(
      seed.center.dx,
      SegmentPlan.floor - PlayerKinematics.crouchedHeight,
      16,
      PlayerKinematics.crouchedHeight,
    );
    final standing = Rect.fromLTWH(
      seed.center.dx,
      SegmentPlan.floor - PlayerKinematics.height,
      16,
      PlayerKinematics.height,
    );
    expect(crouched.overlaps(seed), isFalse);
    expect(standing.overlaps(seed), isTrue);

    boss.update(boss.attackTime, player);
    expect(boss.phase, BossPhase.exposed);
    final chicken = Rect.fromLTWH(boss.center - 8, boss.body.top - 22, 16, 24);
    expect(boss.stomp(chicken, boss.body.top - 1, true), isTrue);
    expect(boss.health, 2);

    // Con dos vidas aún no se enfurece: la siguiente raíz es única.
    boss.update(.62, player);
    expect(boss.phase, BossPhase.warning);
    expect(boss.instruction, 'Salta las raíces');
    expect(boss.warnings.length, 1);
    boss.update(boss.warningTime, player);
    expect(boss.phase, BossPhase.attack);
    expect(boss.hazards.length, 1);
    boss.update(boss.attackTime, player);
    expect(boss.phase, BossPhase.exposed);

    // Segundo pisotón: con una vida restante se enfurece.
    expect(boss.stomp(chicken, boss.body.top - 1, true), isTrue);
    expect(boss.health, 1);
    boss.update(.62, player);
    expect(boss.phase, BossPhase.warning);
    expect(boss.instruction, 'Agáchate ante las semillas');
    boss.update(boss.warningTime, player);
    expect(boss.phase, BossPhase.attack);
    expect(boss.hazards.length, 2);
    boss.update(boss.attackTime, player);
    boss.update(boss.exposedTime, player);
    expect(boss.phase, BossPhase.warning);
    expect(boss.instruction, 'Salta las raíces y esquiva la semilla');
    expect(boss.warnings.length, 3);
    boss.update(boss.warningTime, player);
    expect(boss.hazards.length, 2);
    boss.update(boss.attackTime * .7, player);
    expect(boss.hazards.any((hazard) => hazard.top == 149), isTrue);
    expect(
      boss.hazards.any((hazard) => hazard.bottom == adventureFloor),
      isTrue,
    );
  });

  test(
    'el Jardín se puede recorrer desde la entrada hasta la bandera',
    () async {
      final game = CravGame(chapter: GameChapter.forest);
      await game.onLoad();
      final pilot = AdventureControls();
      for (
        var i = 0;
        i < 120 * 220 && !game.chapterComplete && game.hud.value.lives > 0;
        i++
      ) {
        pilot.step(game);
      }

      expect(
        game.chapterComplete,
        isTrue,
        reason:
            '${game.hud.value} ${game.debugPlayer} ${game.debugSectionTitles} '
            'tiempo ${game.elapsedSeconds} fase ${game.debugArena?.phase}',
      );
      expect(game.elapsedSeconds, inInclusiveRange(60, 90));
      expect(game.debugArena?.phase, BossPhase.defeated);
    },
  );

  test(
    'el Guardián entrega el segundo fragmento y la bandera cierra el capítulo',
    () async {
      const channel = MethodChannel('crav_chicken/endless_record');
      final messenger = binding.defaultBinaryMessenger;
      var stored = false;
      var saves = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'readForestFragment') return stored;
        if (call.method == 'saveForestFragment') {
          stored = true;
          saves++;
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final game = CravGame(chapter: GameChapter.forest);
      await game.onLoad();
      game.debugStartAtSegment(GameChapter.forest.bossIndex);
      final pilot = AdventureControls();
      for (var i = 0; i < 120 * 120 && !game.fragmentRecovered; i++) {
        pilot.step(game);
      }
      expect(
        game.fragmentRecovered,
        isTrue,
        reason: '${game.hud.value} ${game.debugArena?.phase}',
      );
      expect(game.chapterComplete, isFalse);
      expect(game.debugArena?.phase, BossPhase.defeated);

      for (var i = 0; i < 120 * 40 && !game.chapterComplete; i++) {
        pilot.step(game);
      }
      expect(game.chapterComplete, isTrue);
      expect(game.progress.value, 100);
      game.update(.6);
      expect(game.showResult.value, isTrue);
      expect(game.debugPlayerClip, CharacterClip.celebrate);
      await game.progressSave;
      expect(await const CampaignProgress().hasForestFragment(), isTrue);
      expect(saves, 1);
    },
  );
}
