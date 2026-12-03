import 'dart:ui';

import 'package:crav_chicken_mobile/game/adventure.dart';
import 'package:crav_chicken_mobile/game/crav_game.dart';
import 'package:crav_chicken_mobile/game/endless_course.dart';
import 'package:crav_chicken_mobile/game/world_art.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'las plantillas enlazan y el generador evita repeticiones consecutivas',
    () {
      for (final plan in SegmentPlan.catalog) {
        expect(plan.ground.first.left, 0);
        expect(plan.ground.last.right, SegmentPlan.width);
        for (final floor in plan.ground) {
          expect(floor.top, SegmentPlan.floor);
          expect(floor.width, greaterThanOrEqualTo(150));
        }
        for (var i = 1; i < plan.ground.length; i++) {
          expect(
            plan.ground[i].left - plan.ground[i - 1].right,
            inInclusiveRange(25, 40),
          );
        }
      }
      for (var seed = 0; seed < 8; seed++) {
        final generator = CourseGenerator(seed);
        SegmentKind? previous;
        var sinceRest = 0;
        final encountered = <SegmentKind>{};
        for (var i = 0; i < 120; i++) {
          final pick = generator.next(CourseGenerator.difficulty(i * 40));
          expect(pick.kind, isNot(previous));
          previous = pick.kind;
          sinceRest =
              pick.kind == SegmentKind.rest || pick.kind == SegmentKind.pantry
              ? 0
              : sinceRest + 1;
          expect(sinceRest, lessThanOrEqualTo(3));
          encountered.add(pick.kind);
        }
        expect(encountered, containsAll(SegmentKind.values));
      }
      expect(CourseGenerator.difficulty(100000), 8);
    },
  );

  test('cada mundo tiene un recorrido firma con saltos alcanzables', () {
    final routes = AdventureWorld.values.map(SegmentPlan.forWorld).toList();
    expect(routes.map((route) => route.routeLabel).toSet().length, 6);

    for (final route in routes) {
      expect(route.routeLabel, isNotNull);
      expect(route.ground.first.left, 0);
      expect(route.ground.last.right, SegmentPlan.width);
      expect(
        route.ground.length == 1 && route.ground.single == SegmentPlan.full,
        isFalse,
        reason: '${route.routeLabel}: the floor must not bypass the challenge',
      );
      final surfaces = [...route.ground, ...route.ledges];
      for (final enemy in route.enemies) {
        expect(
          surfaces.any((platform) => platform.top == enemy.floor),
          isTrue,
          reason: '${route.routeLabel}: enemy has no supporting platform',
        );
      }
      for (final box in route.boxes) {
        expect(
          surfaces.any((platform) => platform.top == box.floor),
          isTrue,
          reason: '${route.routeLabel}: reward has no supporting platform',
        );
      }
      for (final shooter in route.shooters) {
        if (shooter.enemy.motion != FoodMotion.flutter) {
          expect(
            surfaces.any((platform) => platform.top == shooter.floor),
            isTrue,
            reason: '${route.routeLabel}: shooter has no supporting platform',
          );
        }
      }
    }

    for (final world in [
      AdventureWorld.valley,
      AdventureWorld.forest,
      AdventureWorld.ice,
    ]) {
      final route = SegmentPlan.forWorld(world);
      final waypoints = [
        route.ground.first,
        ...route.ledges,
        route.ground.last,
      ];
      final surfaces = [...route.ground, ...route.ledges];
      final collisionSolids = [
        ...surfaces,
        for (final box in route.boxes) Rect.fromLTWH(box.x, box.y, 18, 18),
      ];
      for (var i = 1; i < waypoints.length; i++) {
        expect(
          PlayerKinematics.canJumpBetween(
            waypoints[i - 1],
            waypoints[i],
            collisionSolids,
          ),
          isTrue,
          reason: '${route.routeLabel}: jump $i is unreachable',
        );
      }
      expect(
        PlayerKinematics.canTraverseRoute(waypoints, collisionSolids),
        isTrue,
        reason: '${route.routeLabel}: the complete jump route is unreachable',
      );
    }

    final garden = SegmentPlan.forWorld(AdventureWorld.forest);
    expect(garden.ground.length, 2);
    expect(garden.shooters, isNotEmpty);
    expect(garden.risingTraps, hasLength(2));
    for (final trap in garden.risingTraps) {
      final warningTime = (trap.period - trap.phase) % trap.period;
      expect(trap.warningAt(warningTime), isTrue);
      expect(trap.activeAt(warningTime + trap.warning + .01), isTrue);
    }

    final ocean = SegmentPlan.forWorld(AdventureWorld.volcano);
    expect(ocean.hazardVolumes.single.rect.top, SegmentPlan.floor);
    expect(ocean.movingPlatforms, hasLength(4));
    expect(
      ocean.movingPlatforms.every(
        (platform) =>
            platform.positionAt(0).top >= 120 &&
            platform.positionAt(platform.period / 2).top >= 120,
      ),
      isTrue,
    );
    expect(SegmentPlan.catalog.any((plan) => plan.loose != null), isTrue);
    expect(SegmentPlan.forWorld(AdventureWorld.factory).ledges, isNotEmpty);
  });

  test('las seis ambientaciones cambian gradualmente y vuelven a comenzar', () {
    for (var i = 1; i <= CourseTheme.values.length; i++) {
      final boundary = i * 250.0;
      final start = CourseClimate.at(boundary - 55);
      final middle = CourseClimate.at(boundary - 27.5);
      final end = CourseClimate.at(boundary);
      expect(start.blend, 0);
      expect(middle.blend, closeTo(.5, .001));
      expect(middle.light, isNot(start.light));
      expect(middle.light, isNot(end.light));
      expect(start.next, end.current);
    }
    expect(CourseClimate.at(750).stars, 1);
    expect(CourseClimate.at(1500).current, CourseTheme.golden);
    expect(CourseGenerator.difficulty(1500), 7);
  });

  test('el parallax lejano y las uniones se dibujan sin huecos', () async {
    Future<Image> load(String name) async {
      final data = await rootBundle.load('assets/game/$name.png');
      final buffer = await ImmutableBuffer.fromUint8List(
        data.buffer.asUint8List(),
      );
      final descriptor = await ImageDescriptor.encoded(buffer);
      final codec = await descriptor.instantiateCodec();
      final image = (await codec.getNextFrame()).image;
      codec.dispose();
      descriptor.dispose();
      buffer.dispose();
      return image;
    }

    final assets = await Future.wait([
      load('parallax'),
      load('miga'),
      load('objetos'),
    ]);
    final world = WorldArt(assets[0], assets[1], assets[2]);
    final before = world.bakeSegment(SegmentPlan.catalog.first, 2);
    final after = world.bakeSegment(SegmentPlan.catalog[4], 3);
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder);
    const viewport = Rect.fromLTWH(0, 0, 384, 216);
    world.drawBackdrop(canvas, viewport, 5318, 16, CourseClimate.at(789));
    canvas.translate(-192, 0);
    canvas.drawPicture(before);
    canvas.translate(384, 0);
    canvas.drawPicture(after);
    final picture = recorder.endRecording();
    final image = await picture.toImage(384, 216);
    final rgba = (await image.toByteData())!;
    for (var x = 0; x < 384; x++) {
      expect(rgba.getUint8((39 * 384 + x) * 4 + 3), 255);
    }
    for (final x in [190, 191, 192, 193]) {
      expect(
        rgba.getUint32((183 * 384 + x) * 4),
        isNot(rgba.getUint32((181 * 384 + x) * 4)),
      );
      expect(rgba.getUint8((183 * 384 + x) * 4 + 3), 255);
    }
    image.dispose();
    picture.dispose();
    before.dispose();
    after.dispose();
    for (final asset in assets) {
      asset.dispose();
    }
  });

  test('el récord cargado se conserva y el nuevo máximo se guarda', () async {
    const channel = MethodChannel('crav_chicken/endless_record');
    final messenger = binding.defaultBinaryMessenger;
    var stored = 1;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'read') return stored;
      if (call.method == 'saveMax') {
        final distance = call.arguments as int;
        if (distance > stored) stored = distance;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final game = CravGame(seed: 123);
    await game.onLoad();
    expect(game.run.value.record, 1);
    game.right = true;
    for (var i = 0; i < 44; i++) {
      game.update(1 / 120);
    }
    game.right = false;
    game.left = true;
    final furthest = game.run.value.meters;
    final points = game.hud.value.score;
    for (var i = 0; i < 45; i++) {
      game.update(1 / 120);
    }
    expect(game.run.value.meters, inInclusiveRange(furthest, furthest + 2));
    final record = game.run.value.meters;
    game.left = false;
    game.right = true;
    for (var i = 0; i < 35; i++) {
      game.update(1 / 120);
    }
    expect(game.run.value.meters, record);
    expect(game.hud.value.score, points);
    expect(game.run.value.newRecord, isTrue);
    game.restart();
    await Future<void>.delayed(Duration.zero);
    expect(game.run.value.meters, 0);
    expect(game.run.value.record, record);
    expect(game.run.value.newRecord, isFalse);
    expect(stored, record);

    final reopened = CravGame();
    await reopened.onLoad();
    expect(reopened.run.value.record, record);
  });
}
